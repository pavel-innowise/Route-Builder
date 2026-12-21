import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/domain/entities/selection_mode.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/presentation/widgets/route_header.dart';
import 'package:route_builder/presentation/widgets/selected_stops_panel.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';
import 'package:route_builder/presentation/widgets/stops_error_state.dart';
import 'package:route_builder/presentation/widgets/stops_empty_state.dart';
import 'package:route_builder/presentation/widgets/stops_search_field.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

/// Highlighted spans (yellow background) inside [row].
List<String> highlightsIn(WidgetTester tester, Finder row) {
  final out = <String>[];
  for (final rich in tester.widgetList<RichText>(
    find.descendant(of: row, matching: find.byType(RichText)),
  )) {
    rich.text.visitChildren((span) {
      if (span is TextSpan &&
          span.style?.backgroundColor != null &&
          span.text != null) {
        out.add(span.text!);
      }
      return true;
    });
  }
  return out;
}

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(StopsSearchField.fieldKey), text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('placeholder text', (tester) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    expect(find.text('Search by name, street, or phone'), findsOneWidget);
  });

  testWidgets(
    '"Sov" is highlighted in "Sova Studio Gallery"; the query is sent trimmed',
    (tester) async {
      final repo = InMemoryStopsRepository(stagingStops);
      await pumpStopsScreen(tester, repo);
      await search(tester, '  Sov ');
      expect(repo.queries.last, 'Sov');
      final row = find.byKey(StopRow.rowKey('stp_1002'));
      expect(row, findsOneWidget);
      expect(highlightsIn(tester, row), ['Sov']);
      expect(find.byKey(StopRow.rowKey('stp_1008')), findsNothing);
    },
  );

  testWidgets('phone digits are highlighted across formatting', (tester) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    await search(tester, '7946 0477');
    expect(highlightsIn(tester, find.byKey(StopRow.rowKey('stp_1002'))), [
      '79460477',
    ]);
  });

  testWidgets('no results → empty state; clearing restores the list', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    await search(tester, 'xyz');
    expect(find.byKey(StopsEmptyState.emptyKey), findsOneWidget);
    expect(find.text('No stop found'), findsOneWidget);
    expect(
      find.text('Try another street or enter an address manually'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(StopsSearchField.clearKey));
    await tester.pumpAndSettle();
    expect(find.byKey(StopsEmptyState.emptyKey), findsNothing);
    expect(find.byKey(StopRow.rowKey('stp_1018')), findsOneWidget);
    expect(find.text('Search by name, street, or phone'), findsOneWidget);
  });

  testWidgets('selected stops keep their pill in results', (tester) async {
    final h = await pumpStopsScreen(
      tester,
      InMemoryStopsRepository(stagingStops),
    );
    // Tal Optic is below the fold, so select it through the provider.
    h.selection.toggle(stagingStops[8]);
    await tester.pump();
    await search(tester, 'Tal');
    expect(find.byKey(StopRow.badgeKey('stp_1008')), findsOneWidget);
    expect(h.selection.selection.count, 1);
  });

  testWidgets(
    'Search active keeps previous results and shows the field spinner',
    (tester) async {
      final repo = ManualStopsRepository();
      await pumpStopsScreen(tester, repo, settle: false);
      repo.last.succeed(stagingStops.take(10).toList());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(StopsSearchField.fieldKey), 'Tal');
      await tester.pump();
      expect(
        find.byKey(StopsSearchField.progressKey),
        findsOneWidget,
        reason: 'debounce pending',
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(StopsSearchField.progressKey),
        findsOneWidget,
        reason: 'request in flight',
      );
      expect(
        find.byKey(StopRow.rowKey('stp_1000')),
        findsOneWidget,
        reason: 'previous results stay',
      );
      repo.last.succeed([stagingStops[8]]);
      await tester.pumpAndSettle();
      expect(find.byKey(StopsSearchField.progressKey), findsNothing);
      expect(find.byKey(StopRow.rowKey('stp_1000')), findsNothing);
    },
  );

  testWidgets('a failed search keeps the selection, panel and header (T080)', (
    tester,
  ) async {
    final repo = InMemoryStopsRepository(stagingStops);
    final h = await pumpStopsScreen(tester, repo);
    h.selection.setMode(SelectionMode.multiStop);
    h.selection.toggle(stagingStops[0]);
    h.selection.toggle(stagingStops[8]);
    await tester.pump();
    final header = tester
        .widget<Text>(find.byKey(RouteHeader.statsKey).first)
        .data;

    repo.nextFailure = const ServerFailure(500);
    await search(tester, 'Tal');
    expect(find.byKey(StopsErrorState.errorKey), findsOneWidget);
    expect(h.selection.selection.count, 2);
    expect(find.byKey(SelectedStopsPanel.panelKey), findsOneWidget);
    expect(
      find.byKey(SelectedStopsPanel.removeKey(stagingStops[8].id)),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.byKey(RouteHeader.statsKey).first).data,
      header,
    );

    await tester.tap(find.byKey(StopsErrorState.retryKey));
    await tester.pumpAndSettle();
    expect(repo.queries.last, 'Tal');
    expect(find.byKey(StopsErrorState.errorKey), findsNothing);
    expect(find.byKey(StopRow.rowKey('stp_1008')), findsOneWidget);
    expect(h.selection.selection.count, 2);
  });
}
