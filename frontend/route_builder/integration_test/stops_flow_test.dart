// End-to-end flow against the local staging server (T071).
//
// Start a fresh server first, because its failure counter is deterministic:
//   cd backend && node server.js 4517
// Then run:
//   flutter test integration_test/stops_flow_test.dart -d macos \
//     --dart-define=API_BASE_URL=http://localhost:4517
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:route_builder/app/app.dart';
import 'package:route_builder/app/di/injection.dart';
import 'package:route_builder/domain/entities/stop.dart';
import 'package:route_builder/domain/services/stop_sorting.dart';
import 'package:route_builder/presentation/providers/selection_provider.dart';
import 'package:route_builder/presentation/providers/stops_provider.dart';
import 'package:route_builder/presentation/screens/instructions_placeholder_screen.dart';
import 'package:route_builder/presentation/screens/stops_screen.dart';
import 'package:route_builder/presentation/widgets/continue_button.dart';
import 'package:route_builder/presentation/widgets/mode_switch.dart';
import 'package:route_builder/presentation/widgets/package_popover.dart';
import 'package:route_builder/presentation/widgets/route_header.dart';
import 'package:route_builder/presentation/widgets/selected_stops_panel.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';
import 'package:route_builder/presentation/widgets/stops_error_state.dart';
import 'package:route_builder/presentation/widgets/stops_search_field.dart';

/// Pumps frames until [done] holds, failing after [timeout].
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  Duration timeout = const Duration(seconds: 15),
  String reason = 'condition',
  String Function()? state,
}) async {
  final end = DateTime.now().add(timeout);
  while (!done()) {
    if (DateTime.now().isAfter(end)) {
      fail('Timed out waiting for $reason; state: ${state?.call()}');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Stops screen flow against the staging server', (tester) async {
    await configureDependencies();
    await tester.pumpWidget(RouteBuilderApp(router: getIt<GoRouter>()));

    BuildContext screen() => tester.element(find.byType(StopsScreen));
    StopsProvider stops() => screen().read<StopsProvider>();
    SelectionProvider selection() => screen().read<SelectionProvider>();
    Stop byName(String name) => stops().stops.firstWhere((s) => s.name == name);

    await pumpUntil(
      tester,
      () => stops().status == StopsStatus.ready && stops().reachedEnd,
      reason: 'first page',
    );

    // 24 unique stops sorted by name (D1, D2, D5).
    final loaded = stops().stops;
    expect(loaded, hasLength(24));
    expect(loaded.map((s) => s.id).toSet(), hasLength(24));
    final sorted = [...loaded]..sort(compareByName);
    expect(loaded.map((s) => s.id), sorted.map((s) => s.id));
    final header = tester.widget<Text>(find.byKey(RouteHeader.statsKey));
    expect(header.data, endsWith('| 24 stops'));

    // One stop mode (default): selecting another stop replaces the first.
    final almond = byName('Almond Patisserie');
    final second = loaded[1];
    await tester.tap(find.byKey(StopRow.rowKey(almond.id)));
    await tester.pump();
    expect(
      find.byKey(ModeSwitch.oneStopKey),
      findsNothing,
      reason: 'mode switch hides',
    );
    await tester.tap(find.byKey(StopRow.rowKey(second.id)));
    await tester.pump();
    expect(selection().selection.items.map((i) => i.stop.id), [second.id]);
    await tester.tap(find.byKey(StopRow.rowKey(second.id)));
    await tester.pump();
    expect(selection().selection.isEmpty, isTrue);

    // Multi-stop: select two stops.
    await tester.tap(find.byKey(ModeSwitch.multiStopKey));
    await tester.pump();
    await tester.tap(find.byKey(StopRow.rowKey(almond.id)));
    await tester.pump();
    await tester.tap(find.byKey(StopRow.rowKey(second.id)));
    await tester.pump();
    expect(selection().selection.items, hasLength(2));
    expect(find.text('Continue (2 stops)'), findsOneWidget);

    // Edit Almond's package count: 1 → 3, then Save.
    await tester.tap(find.byKey(StopRow.badgeKey(almond.id)));
    await tester.pumpAndSettle();
    expect(find.byKey(PackagePopover.popoverKey), findsOneWidget);
    await tester.tap(find.byKey(PackagePopover.plusKey));
    await tester.tap(find.byKey(PackagePopover.plusKey));
    await tester.pump();
    await tester.tap(find.byKey(PackagePopover.saveKey));
    await tester.pumpAndSettle();
    expect(selection().selection.packagesOf(almond.id), 3);
    expect(
      tester.widget<Text>(find.byKey(RouteHeader.statsKey)).data,
      '4 packages',
    );

    // Search "Sov": only Sova Studio Gallery; selection survives the search.
    await tester.enterText(find.byKey(StopsSearchField.fieldKey), 'Sov');
    await pumpUntil(
      tester,
      () =>
          stops().activeQuery == 'Sov' &&
          !stops().isLoadingFirstPage &&
          stops().status == StopsStatus.ready,
      reason: 'search results',
    );
    expect(stops().stops.map((s) => s.name), ['Sova Studio Gallery']);
    expect(selection().selection.items, hasLength(2));

    // Several more searches push the request count past the server's planned
    // 500 (every 9th request) and 503 (every 14th). The client retries once,
    // so no error state should appear (D10).
    for (final q in [
      'Tal',
      'Pil',
      'Alm',
      'Fl',
      'King',
      '0202',
      'Bridge',
      'Sh',
    ]) {
      await tester.enterText(find.byKey(StopsSearchField.fieldKey), q);
      await pumpUntil(
        tester,
        () =>
            stops().activeQuery == q &&
            !stops().isLoadingFirstPage &&
            (stops().status == StopsStatus.ready ||
                stops().status == StopsStatus.empty ||
                stops().status == StopsStatus.error),
        reason: 'search "$q"',
        state: () =>
            'raw=${stops().rawQuery} active=${stops().activeQuery} '
            'status=${stops().status} n=${stops().stops.length} '
            'retryIn=${stops().retryInSeconds}',
      );
      expect(
        find.byKey(StopsErrorState.errorKey),
        findsNothing,
        reason: 'search "$q"',
      );
    }

    // Clear the search: the full list returns.
    await tester.enterText(find.byKey(StopsSearchField.fieldKey), '');
    await pumpUntil(
      tester,
      () =>
          stops().activeQuery.isEmpty &&
          !stops().isLoadingFirstPage &&
          stops().status == StopsStatus.ready &&
          stops().reachedEnd,
      reason: 'cleared search',
    );
    expect(stops().stops, hasLength(24));

    // Remove the second stop from the selected panel.
    await tester.tap(find.byKey(SelectedStopsPanel.removeKey(second.id)));
    await tester.pump();
    expect(selection().selection.items.map((i) => i.stop.id), [almond.id]);

    // Continue → Instructions placeholder with the right arguments.
    await tester.tap(find.byKey(ContinueButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(InstructionsPlaceholderScreen.screenKey), findsOneWidget);
    final args = tester
        .widget<InstructionsPlaceholderScreen>(
          find.byType(InstructionsPlaceholderScreen),
        )
        .args;
    expect(args.stops.map((s) => (s.stopId, s.packages)), [(almond.id, 3)]);

    // Back keeps the selection (Instructions is pushed).
    getIt<GoRouter>().pop();
    await tester.pumpAndSettle();
    expect(selection().selection.packagesOf(almond.id), 3);
  });
}
