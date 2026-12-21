import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/theme/app_colors.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/widgets/card_header.dart';
import 'package:route_builder/presentation/widgets/feed_position_indicator.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instruction_card.dart';
import 'package:route_builder/presentation/widgets/last_delivery_photos.dart';
import 'package:route_builder/presentation/widgets/remove_from_route_background.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final a = stagingStops[2];
  final b = stagingStops[8];
  final c = stagingStops[6];

  late ScriptedRoutesRepository repo;
  late InstructionsSession session;

  setUp(() {
    repo = ScriptedRoutesRepository();
    session = InstructionsSession([a, b, c]);
    for (final s in [a, b, c]) {
      session.draft.setText(s.id, 'Text');
    }
  });

  Finder card(String id) => find.byKey(InstructionsScreen.cardKey(id));

  /// Swipes start on the card header (the field handles its own drags).
  Finder grip(String id) => find.byKey(CardHeader.addressKey(id));

  Rect cardRect(WidgetTester tester, String id) => tester.getRect(
    find.descendant(of: card(id), matching: find.byType(InstructionCard)),
  );

  List<String> ids() =>
      session.selection.selection.items.map((s) => s.stop.id).toList();

  testWidgets('dragging right reveals "Remove from route"', (tester) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    final gesture = await tester.startGesture(tester.getCenter(grip(a.id)));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveBy(const Offset(110, 0));
    await tester.pump();

    final area = find.byKey(RemoveFromRouteBackground.areaKey);
    expect(area, findsOneWidget);
    final box = tester.widget<DecoratedBox>(area);
    expect((box.decoration as BoxDecoration).color, AppColors.removeArea);
    expect(find.text(AppStrings.removeFromRoute), findsOneWidget);
    expect(cardRect(tester, a.id).left, greaterThan(16 + 100));

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('released below half the width, the card springs back (SC-008)', (
    tester,
  ) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    final left = cardRect(tester, a.id).left;
    await tester.drag(grip(a.id), const Offset(150, 0));
    await tester.pumpAndSettle();
    expect(ids(), [a.id, b.id, c.id]);
    expect(cardRect(tester, a.id).left, left);
  });

  testWidgets('past half the width the stop is removed', (tester) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.drag(grip(a.id), const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(ids(), [b.id, c.id]);
    expect(card(a.id), findsNothing);
    expect(find.byKey(FeedPositionIndicator.markKey(2)), findsNothing);
    expect(
      tester.getSemantics(find.byKey(FeedPositionIndicator.indicatorKey)).label,
      'Stop 1 of 2',
    );
  });

  testWidgets('a swipe that starts on the photos block also removes', (
    tester,
  ) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.drag(
      find.byKey(LastDeliveryPhotos.blockKey(a.id)),
      const Offset(260, 0),
    );
    await tester.pumpAndSettle();
    expect(ids(), [b.id, c.id]);
  });

  testWidgets('a left drag and a mostly vertical drag never remove', (
    tester,
  ) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.drag(grip(a.id), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.drag(grip(a.id), const Offset(60, -300));
    await tester.pumpAndSettle();
    expect(ids(), [a.id, b.id, c.id]);
  });

  testWidgets('the "Remove from route" semantics action removes', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    final node = tester.getSemantics(card(a.id));
    final action = CustomSemanticsAction.getIdentifier(
      const CustomSemanticsAction(label: AppStrings.removeFromRoute),
    );
    node.owner!.performAction(node.id, SemanticsAction.customAction, action);
    await tester.pumpAndSettle();
    expect(ids(), [b.id, c.id]);
    handle.dispose();
  });

  testWidgets('removing the only stop returns to Stops', (tester) async {
    session = InstructionsSession([a]);
    session.draft.setText(a.id, 'Text');
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.drag(grip(a.id), const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(session.navigator.backToStopsCalls, 1);
  });

  testWidgets('no swipe while the route is being created', (tester) async {
    repo.holdCreate = Completer<void>();
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    await tester.drag(grip(a.id), const Offset(260, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(ids(), [a.id, b.id, c.id]);
    repo.holdCreate!.complete();
    await tester.pumpAndSettle();
  });
}
