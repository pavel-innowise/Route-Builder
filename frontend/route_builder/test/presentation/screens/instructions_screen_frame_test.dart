import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/theme/app_colors.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/widgets/card_header.dart';
import 'package:route_builder/presentation/widgets/feed_position_indicator.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instruction_card.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final sova = stagingStops[2];
  final tal = stagingStops[8];
  final zita = stagingStops[6];
  final roma = stagingStops[15];

  Color markColor(WidgetTester tester, int i) {
    final box = tester.widget<AnimatedContainer>(
      find.byKey(FeedPositionIndicator.markKey(i)),
    );
    return (box.decoration! as BoxDecoration).color!;
  }

  double markHeight(WidgetTester tester, int i) =>
      tester.getSize(find.byKey(FeedPositionIndicator.markKey(i))).height;

  testWidgets('one card per stop in selection order with header texts', (
    tester,
  ) async {
    final session = InstructionsSession(
      [sova, tal, zita],
      packages: {sova.id: 6, tal.id: 3},
    );
    await pumpInstructionsScreen(tester, session);

    expect(find.byKey(InstructionsScreen.screenKey), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(CardHeader.nameKey(sova.id))).data,
      'Sova Studio Gallery',
    );
    expect(
      tester.widget<Text>(find.byKey(CardHeader.packagesKey(sova.id))).data,
      '6×',
    );
    expect(
      tester.widget<Text>(find.byKey(CardHeader.addressKey(sova.id))).data,
      '42 King St, Northbridge',
    );
    expect(find.byKey(InstructionCard.captionKey(sova.id)), findsOneWidget);
    expect(find.text(AppStrings.instructionsCaption), findsWidgets);

    // The next card is partly visible below the active one.
    expect(find.byKey(InstructionsScreen.cardKey(tal.id)), findsOneWidget);
    final active = tester.getRect(
      find.byKey(InstructionsScreen.cardKey(sova.id)),
    );
    final next = tester.getRect(find.byKey(InstructionsScreen.cardKey(tal.id)));
    expect(next.top, greaterThan(active.top));
    expect(next.top, lessThan(844));
  });

  testWidgets('the active card is in the centre of the feed (design 139 px)', (
    tester,
  ) async {
    final session = InstructionsSession([sova, tal]);
    await pumpInstructionsScreen(tester, session);
    final card = tester.getRect(
      find.descendant(
        of: find.byKey(InstructionsScreen.cardKey(sova.id)),
        matching: find.byType(InstructionCard),
      ),
    );
    expect(card.height, 420);
    expect(card.left, 16);
    expect(card.top, closeTo(47 + 139, 2));
  });

  testWidgets('a long name is cut and the package count stays whole', (
    tester,
  ) async {
    final session = InstructionsSession([roma]);
    await pumpInstructionsScreen(tester, session);
    final name = tester.widget<Text>(find.byKey(CardHeader.nameKey(roma.id)));
    expect(name.overflow, TextOverflow.ellipsis);
    expect(name.maxLines, 1);
    final count = tester.getRect(find.byKey(CardHeader.packagesKey(roma.id)));
    final nameRect = tester.getRect(find.byKey(CardHeader.nameKey(roma.id)));
    expect(count.left, greaterThanOrEqualTo(nameRect.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('indicator marks follow the active card', (tester) async {
    final session = InstructionsSession([sova, tal, zita]);
    final provider = await pumpInstructionsScreen(tester, session);
    expect(markHeight(tester, 0), 16);
    expect(markColor(tester, 0), AppColors.primary);
    expect(markHeight(tester, 1), 5);
    expect(markColor(tester, 1), AppColors.indicatorDot);

    await tester.drag(
      find.byKey(InstructionsScreen.feedKey),
      const Offset(0, -440),
    );
    await tester.pumpAndSettle();
    expect(provider.activeIndex, 1);
    expect(markHeight(tester, 1), 16);
    expect(markHeight(tester, 0), 5);
    expect(
      tester.getSemantics(find.byKey(FeedPositionIndicator.indicatorKey)).label,
      'Stop 2 of 3',
    );
  });

  testWidgets('one stop: one card and one mark', (tester) async {
    final session = InstructionsSession([sova]);
    await pumpInstructionsScreen(tester, session);
    expect(find.byType(InstructionCard), findsOneWidget);
    expect(find.byKey(FeedPositionIndicator.markKey(0)), findsOneWidget);
    expect(find.byKey(FeedPositionIndicator.markKey(1)), findsNothing);
  });

  testWidgets('Finish is pinned and does not scroll with the feed', (
    tester,
  ) async {
    final session = InstructionsSession([sova, tal, zita]);
    await pumpInstructionsScreen(tester, session);
    final before = tester.getRect(find.byKey(FinishButtonBar.buttonKey));
    expect(before.height, 52);
    expect(before.bottom, closeTo(844 - 34, 0.5));
    await tester.drag(
      find.byKey(InstructionsScreen.feedKey),
      const Offset(0, -440),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(FinishButtonBar.buttonKey)), before);
    expect(find.text(AppStrings.finishInstructions), findsOneWidget);
  });

  testWidgets('an empty selection goes back to Stops', (tester) async {
    final session = InstructionsSession([sova]);
    await pumpInstructionsScreen(tester, session);
    session.selection.removeStop(sova.id);
    await tester.pumpAndSettle();
    expect(session.navigator.backToStopsCalls, 1);
  });
}
