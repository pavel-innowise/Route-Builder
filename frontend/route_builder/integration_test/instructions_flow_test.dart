// End-to-end Instructions flow against the local staging server (T074).
//
// Start a fresh server first (its failure counters are deterministic):
//   cd backend && node server.js 4517
// Then run:
//   flutter test integration_test/instructions_flow_test.dart -d macos \
//     --dart-define=API_BASE_URL=http://localhost:4517
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:route_builder/app/app.dart';
import 'package:route_builder/app/di/injection.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/domain/entities/route_submission.dart';
import 'package:route_builder/domain/entities/selection_mode.dart';
import 'package:route_builder/domain/entities/stop.dart';
import 'package:route_builder/presentation/providers/instructions_provider.dart';
import 'package:route_builder/presentation/providers/selection_provider.dart';
import 'package:route_builder/presentation/providers/stops_provider.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/screens/stops_screen.dart';
import 'package:route_builder/presentation/widgets/continue_button.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';

Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  Duration timeout = const Duration(seconds: 30),
  String reason = 'condition',
}) async {
  final end = DateTime.now().add(timeout);
  while (!done()) {
    if (DateTime.now().isAfter(end)) fail('Timed out waiting for $reason');
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Instructions flow against the staging server', (tester) async {
    await configureDependencies();
    await tester.pumpWidget(RouteBuilderApp(router: getIt<GoRouter>()));

    BuildContext stopsScreen() => tester.element(find.byType(StopsScreen));
    StopsProvider stops() => stopsScreen().read<StopsProvider>();
    SelectionProvider selection() => stopsScreen().read<SelectionProvider>();

    await pumpUntil(
      tester,
      () => stops().status == StopsStatus.ready && stops().reachedEnd,
      reason: 'stops loaded',
    );

    // Three stops, including Sova Studio Gallery (stp_1002: the server
    // rejects its first notify, D20).
    Stop byId(String id) => stops().stops.firstWhere((s) => s.id == id);
    final picked = [byId('stp_1002'), byId('stp_1003'), byId('stp_1004')];
    selection().setMode(SelectionMode.multiStop);
    for (final s in picked) {
      selection().toggle(s);
    }
    await tester.pump();
    await tester.tap(find.byKey(ContinueButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(InstructionsScreen.screenKey), findsOneWidget);

    final instructions = tester
        .element(find.byType(InstructionsScreen))
        .read<InstructionsProvider>();

    // Fill the first card by typing, the second through the provider, and
    // leave the third empty.
    await tester.enterText(
      find.byKey(InstructionsField.fieldKey(picked[0].id)),
      'Leave it at the main entrance with the guard.',
    );
    instructions.setText(picked[1].id, 'Back door, ring twice.');
    await tester.pump();

    // Finish with an empty card: warning, nothing sent.
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    expect(instructions.missingIds, {picked[2].id});
    expect(instructions.activeIndex, 2);
    expect(
      find.byKey(InstructionsField.warningKey(picked[2].id)),
      findsOneWidget,
    );
    expect(instructions.submission.phase, SubmissionPhase.idle);

    // Fill it and finish: the route is created and every stop notified.
    // Set through the provider: on a macOS test window that is not in front,
    // typing right after the feed moved (and dropped focus) does not always
    // reach the field. Typing is covered by the first card and widget tests.
    instructions.setText(picked[2].id, 'Parking at the back.');
    await tester.pump();
    expect(
      find.byKey(InstructionsField.warningKey(picked[2].id)),
      findsNothing,
    );
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await pumpUntil(
      tester,
      () =>
          find.byType(StopsScreen).evaluate().isNotEmpty &&
          find.byType(InstructionsScreen).evaluate().isEmpty,
      reason: 'back on Stops',
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.routeSent), findsOneWidget);
    expect(selection().selection.isEmpty, isTrue);
  });
}
