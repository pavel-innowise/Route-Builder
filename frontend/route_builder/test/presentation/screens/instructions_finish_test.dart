import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/notify_outcome.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instructions_banner.dart';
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
      ..setText(a.id, 'Front door')
      ..setText(b.id, 'Back door');
  });

  TextField field(WidgetTester tester, String id) =>
      tester.widget<TextField>(find.byKey(InstructionsField.fieldKey(id)));

  testWidgets('text is kept when scrolling away and back (FR-022)', (
    tester,
  ) async {
    session.draft.setText(a.id, '');
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.enterText(
      find.byKey(InstructionsField.fieldKey(a.id)),
      'Ring twice',
    );
    await tester.pump();
    final feed = find.byKey(InstructionsScreen.feedKey);
    await tester.drag(feed, const Offset(0, -440));
    await tester.pumpAndSettle();
    await tester.drag(feed, const Offset(0, 440));
    await tester.pumpAndSettle();
    expect(field(tester, a.id).controller!.text, 'Ring twice');
    expect(session.draft.textOf(a.id), 'Ring twice');
  });

  testWidgets('Finish sends the route and returns to Stops with a message', (
    tester,
  ) async {
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    expect(repo.creates, hasLength(1));
    expect(session.navigator.backToStopsCalls, 1);
    expect(session.navigator.messages, [AppStrings.routeSent]);
  });

  testWidgets('fields are read-only and a spinner shows while creating', (
    tester,
  ) async {
    repo.holdCreate = Completer<void>();
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    expect(field(tester, a.id).readOnly, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    expect(repo.creates, hasLength(1), reason: 'no second create');

    repo.holdCreate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('create failure shows the banner and keeps fields editable', (
    tester,
  ) async {
    repo.createResults.add(const Err(NetworkFailure()));
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(InstructionsBannerView.bannerKey), findsOneWidget);
    expect(find.text(AppStrings.createRouteFailed), findsOneWidget);
    expect(field(tester, a.id).readOnly, isFalse);
  });

  testWidgets('a stop not notified is marked and its field is read-only', (
    tester,
  ) async {
    repo.notifyScript[a.id] = [
      const Ok(NotifyRejected('x')),
      const Ok(NotifyRejected('x')),
    ];
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(InstructionsField.notSentKey(a.id)), findsOneWidget);
    expect(field(tester, a.id).readOnly, isTrue);
    expect(find.textContaining(a.name), findsWidgets);
  });

  testWidgets('429 shows a countdown on the button', (tester) async {
    repo.createResults.add(
      const Err(RateLimitedFailure(Duration(seconds: 30))),
    );
    final provider = await pumpInstructionsScreen(
      tester,
      session,
      build: withSubmit(repo),
    );
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    await tester.pump();
    expect(find.text(AppStrings.retryIn(30)), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    provider.dispose(); // stops the countdown timer
  });

  testWidgets('pausing the app while creating does not lose the result', (
    tester,
  ) async {
    repo.holdCreate = Completer<void>();
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    repo.holdCreate!.complete();
    await tester.pump();
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(repo.creates, hasLength(1));
    expect(session.navigator.backToStopsCalls, 1);
  });

  testWidgets('typed text survives the app going to the background (T086)', (
    tester,
  ) async {
    session.draft.setText(a.id, '');
    await pumpInstructionsScreen(tester, session, build: withSubmit(repo));
    await tester.enterText(
      find.byKey(InstructionsField.fieldKey(a.id)),
      'Gate code 4321',
    );
    await tester.pump();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(field(tester, a.id).controller!.text, 'Gate code 4321');
    expect(session.draft.textOf(a.id), 'Gate code 4321');
    expect(find.text(AppStrings.counter(14, 200)), findsOneWidget);
    expect(repo.creates, isEmpty);
  });
}
