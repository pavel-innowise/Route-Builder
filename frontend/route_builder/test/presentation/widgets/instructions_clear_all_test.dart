import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/theme/app_typography.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final a = stagingStops[0];
  final b = stagingStops[1];

  late ScriptedRoutesRepository repo;
  late InstructionsSession session;

  setUp(() {
    repo = ScriptedRoutesRepository();
    session = InstructionsSession([a, b]);
    session.draft
      ..setText(a.id, 'Leave it at the main entrance with the guard.')
      ..setText(b.id, 'Back door');
  });

  Text clearText(WidgetTester tester, String id) => tester.widget<Text>(
    find.descendant(
      of: find.byKey(InstructionsField.clearKey(id)),
      matching: find.text(AppStrings.clearAll),
    ),
  );

  String counter(WidgetTester tester, String id) =>
      tester.widget<Text>(find.byKey(InstructionsField.counterKey(id))).data!;

  testWidgets('active with text; tap clears the field and the counter', (
    tester,
  ) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    expect(clearText(tester, a.id).style, AppTypography.clearAll);
    expect(clearText(tester, a.id).style!.decoration, TextDecoration.underline);

    await tester.tap(find.byKey(InstructionsField.clearKey(a.id)));
    await tester.pump();
    expect(session.draft.textOf(a.id), isEmpty);
    expect(counter(tester, a.id), '0/200');
    final field = tester.widget<TextField>(
      find.byKey(InstructionsField.fieldKey(a.id)),
    );
    expect(field.controller!.text, isEmpty);
    expect(field.decoration!.hintText, AppStrings.instructionsPlaceholder);
    expect(clearText(tester, a.id).style, AppTypography.clearAllInactive);
    expect(clearText(tester, a.id).style!.color, const Color(0xFF93A3AC));
  });

  testWidgets('inactive when empty: tapping does nothing', (tester) async {
    session.draft.setText(a.id, '');
    var notified = 0;
    session.draft.addListener(() => notified++);
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(InstructionsField.clearKey(a.id)));
    await tester.pump();
    expect(notified, 0);
  });

  testWidgets('disabled while the route is being created', (tester) async {
    repo.holdCreate = Completer<void>();
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    await tester.tap(find.byKey(InstructionsField.clearKey(a.id)));
    await tester.pump();
    expect(session.draft.textOf(a.id), isNotEmpty);
    expect(clearText(tester, a.id).style, AppTypography.clearAllInactive);
    repo.holdCreate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a cleared card shows the warning after a Finish attempt', (
    tester,
  ) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(InstructionsField.clearKey(a.id)));
    await tester.pump();
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(InstructionsField.warningKey(a.id)), findsOneWidget);
    expect(repo.creates, isEmpty);
  });
}
