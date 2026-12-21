import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/theme/app_colors.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final a = stagingStops[0];
  final b = stagingStops[1];
  final c = stagingStops[2];

  late ScriptedRoutesRepository repo;
  late InstructionsSession session;

  setUp(() {
    repo = ScriptedRoutesRepository();
    session = InstructionsSession([a, b, c]);
    session.draft.setText(a.id, 'Front door');
  });

  Border? fieldBorder(WidgetTester tester, String id) {
    final box = tester.widget<Container>(
      find
          .ancestor(
            of: find.byKey(InstructionsField.fieldKey(id)),
            matching: find.byType(Container),
          )
          .first,
    );
    return (box.decoration as BoxDecoration?)?.border as Border?;
  }

  testWidgets('warnings appear only on the empty cards after Finish', (
    tester,
  ) async {
    final provider = await pumpInstructionsScreen(
      tester,
      session,
      build: withSubmit(repo),
    );
    expect(find.text(AppStrings.instructionsMissing), findsNothing);

    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();

    expect(repo.creates, isEmpty);
    expect(provider.activeIndex, 1, reason: 'feed moved to the first empty');
    expect(find.byKey(InstructionsField.warningKey(b.id)), findsOneWidget);
    expect(find.byKey(InstructionsField.warningKey(a.id)), findsNothing);
    final border = fieldBorder(tester, b.id)!;
    expect(border.top.color, AppColors.warning);
    expect(border.top.width, 1.5);
    expect(find.text('!'), findsWidgets);
  });

  testWidgets('typing a letter removes the warning', (tester) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(InstructionsField.fieldKey(b.id)), 'G');
    await tester.pump();
    expect(find.byKey(InstructionsField.warningKey(b.id)), findsNothing);
  });

  testWidgets('the warning is announced to screen readers', (tester) async {
    final announced = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final data = (message as Map)['data'] as Map?;
        final text = data?['message'];
        if (text is String) announced.add(text);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          ),
    );
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    expect(announced, contains(AppStrings.instructionsMissing));
  });

  testWidgets('keyboard open: the field and warning stay above it, '
      'Finish is covered (FR-038)', (tester) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(InstructionsField.fieldKey(b.id)));
    await tester.pump();

    const keyboard = 336.0;
    tester.view.viewInsets = FakeViewPadding(
      bottom: keyboard * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    const keyboardTop = 844 - keyboard;
    final warning = tester.getRect(
      find.byKey(InstructionsField.warningKey(b.id)),
    );
    expect(warning.bottom, lessThanOrEqualTo(keyboardTop));
    final finish = tester.getRect(find.byKey(FinishButtonBar.buttonKey));
    expect(finish.top, greaterThan(keyboardTop), reason: 'covered');
    expect(find.byKey(InstructionsScreen.feedKey), findsOneWidget);
  });

  testWidgets('no warnings while the user has not tried to finish', (
    tester,
  ) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    expect(find.byKey(InstructionsField.warningKey(c.id)), findsNothing);
    expect(fieldBorder(tester, a.id)!.top.color, isNot(AppColors.warning));
  });
}
