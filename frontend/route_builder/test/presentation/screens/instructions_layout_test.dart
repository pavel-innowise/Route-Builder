import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/domain/entities/stop.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/widgets/card_header.dart';
import 'package:route_builder/presentation/widgets/feed_position_indicator.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instruction_card.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final three = [stagingStops[2], stagingStops[8], stagingStops[6]];

  Rect cardRect(WidgetTester tester, String id) => tester.getRect(
    find.descendant(
      of: find.byKey(InstructionsScreen.cardKey(id)),
      matching: find.byType(InstructionCard),
    ),
  );

  const sizes = <String, Size>{
    '320×568': Size(320, 568),
    '390×844': Size(390, 844),
    '430×932': Size(430, 932),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('$name at text scale $scale: no overflow, Finish visible', (
        tester,
      ) async {
        final session = InstructionsSession(three);
        session.draft.setText(three[0].id, 'Leave it at the main entrance.');
        await pumpInstructionsScreen(
          tester,
          session,
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);

        final finish = tester.getRect(find.byKey(FinishButtonBar.buttonKey));
        expect(finish.bottom, lessThanOrEqualTo(size.height - 12));
        expect(finish.left, greaterThanOrEqualTo(0));
        expect(finish.right, lessThanOrEqualTo(size.width));

        final card = cardRect(tester, three[0].id);
        expect(card.top, greaterThanOrEqualTo(0));
        expect(card.bottom, lessThanOrEqualTo(finish.top));
        expect(card.left, 16);
        expect(card.right, size.width - 16);

        // Content scrolls inside the card when it is taller than the card.
        final field = find.byKey(InstructionsField.fieldKey(three[0].id));
        await tester.ensureVisible(field);
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('safe areas: the feed starts below the top inset', (
    tester,
  ) async {
    final session = InstructionsSession(three);
    await pumpInstructionsScreen(
      tester,
      session,
      padding: const EdgeInsets.only(top: 59, bottom: 34),
    );
    final card = cardRect(tester, three[0].id);
    expect(card.top, greaterThan(59));
    final finish = tester.getRect(find.byKey(FinishButtonBar.buttonKey));
    expect(finish.bottom, closeTo(844 - 34, 0.5));
  });

  testWidgets('keyboard open on a small phone keeps the field visible', (
    tester,
  ) async {
    final session = InstructionsSession(three);
    await pumpInstructionsScreen(tester, session, size: const Size(320, 568));
    await tester.tap(find.byKey(InstructionsField.fieldKey(three[0].id)));
    await tester.pump();
    tester.view.viewInsets = FakeViewPadding(
      bottom: 260 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final counter = tester.getRect(
      find.byKey(InstructionsField.counterKey(three[0].id)),
    );
    expect(counter.bottom, lessThanOrEqualTo(568 - 260));
  });

  testWidgets('one stop: a single card and mark', (tester) async {
    final session = InstructionsSession([three[0]]);
    await pumpInstructionsScreen(tester, session);
    expect(find.byType(InstructionCard), findsOneWidget);
    expect(find.byKey(FeedPositionIndicator.markKey(0)), findsOneWidget);
  });

  testWidgets('30 stops: the indicator shrinks to fit the feed', (
    tester,
  ) async {
    final many = <Stop>[
      for (var i = 0; i < 30; i++) stop('stp_${3000 + i}', 'Stop number $i'),
    ];
    final session = InstructionsSession(many);
    await pumpInstructionsScreen(tester, session, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
    final indicator = tester.getRect(
      find.byKey(FeedPositionIndicator.indicatorKey),
    );
    expect(indicator.top, greaterThanOrEqualTo(0));
    expect(
      indicator.bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(FinishButtonBar.buttonKey)).top,
      ),
    );
    expect(find.byKey(FeedPositionIndicator.markKey(29)), findsOneWidget);
    expect(find.byKey(CardHeader.nameKey(many[0].id)), findsOneWidget);
  });
}
