// Quickstart checks 1–9 against the local staging server (T083), run as an
// automated pass. Takes about two minutes: check 9 waits for a fresh
// rate-limit window.
//
// Start a fresh server first:
//   cd backend && node server.js 4517
// Then run:
//   flutter test integration_test/instructions_live_checks_test.dart -d macos \
//     --dart-define=API_BASE_URL=http://localhost:4517
//
// Photo images come from the URLs the server returns (picsum.photos), so
// check 2's image download needs network access.
import 'dart:io';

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
import 'package:route_builder/presentation/providers/last_delivery_photos_provider.dart';
import 'package:route_builder/presentation/providers/selection_provider.dart';
import 'package:route_builder/presentation/providers/stops_provider.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/screens/stops_screen.dart';
import 'package:route_builder/presentation/widgets/card_header.dart';
import 'package:route_builder/presentation/widgets/continue_button.dart';
import 'package:route_builder/presentation/widgets/drop_off_photo_entry.dart';
import 'package:route_builder/presentation/widgets/feed_position_indicator.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instructions_banner.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';
import 'package:route_builder/presentation/widgets/last_delivery_photos.dart';
import 'package:route_builder/presentation/widgets/photo_tile.dart';

const String _base = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:4000',
);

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

/// `GET /health`: status and Retry-After.
Future<(int, int?)> health() async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(Uri.parse('$_base/health')))
        .close();
    await response.drain<void>();
    return (
      response.statusCode,
      int.tryParse(response.headers.value('retry-after') ?? ''),
    );
  } finally {
    client.close();
  }
}

final Stopwatch _clock = Stopwatch()..start();

void log(String line) {
  // ignore: avoid_print
  print(
    'CHECK [${(_clock.elapsedMilliseconds / 1000).toStringAsFixed(1)} s] $line',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('quickstart checks 1–9', (tester) async {
    await configureDependencies();
    await tester.pumpWidget(RouteBuilderApp(router: getIt<GoRouter>()));
    final router = getIt<GoRouter>();

    BuildContext stopsScreen() => tester.element(find.byType(StopsScreen));
    StopsProvider stops() => stopsScreen().read<StopsProvider>();
    SelectionProvider selection() => stopsScreen().read<SelectionProvider>();
    BuildContext screen() => tester.element(find.byType(InstructionsScreen));
    InstructionsProvider instructions() =>
        screen().read<InstructionsProvider>();
    LastDeliveryPhotosProvider photos() =>
        screen().read<LastDeliveryPhotosProvider>();

    await pumpUntil(
      tester,
      () => stops().status == StopsStatus.ready && stops().reachedEnd,
      reason: 'stops loaded',
    );
    Stop byId(String id) => stops().stops.firstWhere((s) => s.id == id);
    final sova = byId('stp_1002'); // 2 photos, the second without an image
    final deli = byId('stp_1003'); // 3 photos
    final none = byId('stp_1000'); // no photos
    final fourth = byId('stp_1001');

    Future<void> continueToInstructions() async {
      await tester.tap(find.byKey(ContinueButton.buttonKey));
      await pumpUntil(
        tester,
        () => find.byType(InstructionsScreen).evaluate().isNotEmpty,
        reason: 'Instructions',
      );
      await tester.pumpAndSettle();
    }

    Future<void> goTo(int index) async {
      instructions().setActive(index);
      final controller = tester
          .widget<PageView>(find.byKey(InstructionsScreen.feedKey))
          .controller!;
      controller.jumpToPage(index);
      await tester.pumpAndSettle();
    }

    String counter(String id) =>
        tester.widget<Text>(find.byKey(InstructionsField.counterKey(id))).data!;

    log('Stops loaded');
    // ---- Check 1: one card per stop, in order; indicator marks = count.
    selection().setMode(SelectionMode.multiStop);
    for (final s in [sova, deli, none, fourth]) {
      selection().toggle(s);
    }
    await tester.pump();
    await continueToInstructions();
    expect(instructions().stops.map((s) => s.stop.id), [
      sova.id,
      deli.id,
      none.id,
      fourth.id,
    ]);
    expect(instructions().activeIndex, 0);
    expect(find.byKey(FeedPositionIndicator.markKey(3)), findsOneWidget);
    expect(find.byKey(FeedPositionIndicator.markKey(4)), findsNothing);
    log('1 PASS: 4 cards in selection order, first active, 4 marks');

    // ---- Check 2: striped loading, then tiles; "no image"; empty text.
    expect(photos().stateOf(sova.id), isA<PhotosLoading>());
    expect(find.byKey(LastDeliveryPhotos.loadingKey(sova.id)), findsOneWidget);
    final started = DateTime.now();
    await pumpUntil(
      tester,
      () => photos().stateOf(sova.id) is! PhotosLoading,
      reason: 'Sova photos',
    );
    final took = DateTime.now().difference(started);
    final sovaState = photos().stateOf(sova.id);
    expect(sovaState, isA<PhotosLoaded>());
    expect((sovaState! as PhotosLoaded).photos, hasLength(2));
    await tester.pump();
    final sovaBlock = find.byKey(LastDeliveryPhotos.blockKey(sova.id));
    expect(
      find.descendant(of: sovaBlock, matching: find.byKey(NoImageTile.tileKey)),
      findsWidgets,
    );
    expect(
      find.descendant(of: sovaBlock, matching: find.text('Entrance')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sovaBlock, matching: find.text('Parking')),
      findsOneWidget,
    );
    // The first image downloads through Dio and decodes.
    bool decoded() => tester
        .widgetList<RawImage>(
          find.descendant(
            of: find.byKey(LastDeliveryPhotos.tileKey(sova.id, 0)),
            matching: find.byType(RawImage),
          ),
        )
        .any((r) => r.image != null);
    bool brokenFirst() => find
        .descendant(
          of: find.byKey(LastDeliveryPhotos.tileKey(sova.id, 0)),
          matching: find.byKey(NoImageTile.tileKey),
        )
        .evaluate()
        .isNotEmpty;
    await pumpUntil(
      tester,
      () => decoded() || brokenFirst(),
      timeout: const Duration(seconds: 25),
      reason: 'first image',
    );
    final imageResult = decoded()
        ? 'image decoded'
        : 'image failed → no-image tile';
    await goTo(2);
    await pumpUntil(
      tester,
      () =>
          photos().stateOf(none.id) is! PhotosLoading &&
          photos().stateOf(none.id) != null,
      reason: 'stp_1000 photos',
    );
    await tester.pump();
    expect(find.text(AppStrings.noPhotos), findsOneWidget);
    await pumpUntil(
      tester,
      () => photos().stateOf(deli.id) is PhotosLoaded,
      reason: 'Deli photos',
    );
    expect((photos().stateOf(deli.id)! as PhotosLoaded).photos, hasLength(3));
    log(
      '2 PASS: loading ${took.inMilliseconds} ms; stp_1002 2 tiles '
      '(no-image tile for url null, labels Entrance/Parking; $imageResult); '
      'stp_1003 3 photos; stp_1000 "No photos from the last delivery"',
    );

    // ---- Check 3: counter, paste 250 → 200/200, Clear all.
    await goTo(0);
    final field0 = find.byKey(InstructionsField.fieldKey(sova.id));
    await tester.enterText(field0, 'R');
    await tester.pump();
    expect(counter(sova.id), '1/200');
    await tester.enterText(field0, 'x' * 250);
    await tester.pump();
    expect(counter(sova.id), '200/200');
    await tester.tap(find.byKey(InstructionsField.clearKey(sova.id)));
    await tester.pump();
    expect(counter(sova.id), '0/200');
    expect(instructions().textOf(sova.id), isEmpty);
    await tester.tap(find.byKey(InstructionsField.clearKey(sova.id)));
    await tester.pump();
    expect(counter(sova.id), '0/200');
    log(
      '3 PASS: 1/200 per character; 250 pasted → 200/200; Clear all → 0/200; '
      'inactive Clear all does nothing',
    );

    // ---- Check 4: text kept across scrolling and Back/Continue.
    // Typing is covered by check 3. On a macOS window that is not in front,
    // a second enterText after an unfocus does not always reach the field
    // (the integration binding uses the real text input), so the text is set
    // through the provider here: this check is about keeping it.
    instructions().setText(sova.id, 'Front door, ring twice.');
    await tester.pump();
    expect(
      instructions().textOf(sova.id),
      'Front door, ring twice.',
      reason: 'typed text reached the draft',
    );
    await goTo(1);
    await goTo(0);
    expect(
      tester.widget<TextField>(field0).controller!.text,
      'Front door, ring twice.',
    );
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(StopsScreen), findsOneWidget);
    await continueToInstructions();
    expect(instructions().textOf(sova.id), 'Front door, ring twice.');
    log(
      '4 PASS: text kept after scrolling away and back, and after Back + '
      'Continue',
    );

    // ---- Check 7: drop-off entry shows "coming soon".
    await tester.tap(find.byKey(DropOffPhotoEntry.entryKey(sova.id)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.dropOffComingSoon), findsOneWidget);
    expect(instructions().stops, hasLength(4));
    log('7 PASS: "coming soon" message, nothing else changed');
    ScaffoldMessenger.of(screen()).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // ---- Check 6: swipe a little → springs back; past half → removed.
    await goTo(3);
    final grip = find.byKey(CardHeader.addressKey(fourth.id));
    final width = tester.getSize(find.byKey(InstructionsScreen.feedKey)).width;
    await tester.drag(grip, Offset(width * 0.3, 0));
    await tester.pumpAndSettle();
    expect(instructions().stops, hasLength(4));
    await tester.drag(grip, Offset(width * 0.8, 0));
    await tester.pumpAndSettle();
    expect(
      instructions().stops.map((s) => s.stop.id),
      isNot(contains(fourth.id)),
    );
    expect(find.byKey(FeedPositionIndicator.markKey(3)), findsNothing);
    router.pop();
    await tester.pumpAndSettle();
    expect(selection().selection.contains(fourth.id), isFalse);
    log(
      '6 PASS: short swipe springs back; long swipe removes; 3 marks; the '
      'stop is no longer selected on Stops',
    );
    await continueToInstructions();

    // ---- Check 5: Finish with an empty card → warning, jump, nothing sent.
    await goTo(0);
    instructions().setText(deli.id, 'Side gate.');
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pumpAndSettle();
    expect(instructions().missingIds, {none.id});
    expect(instructions().activeIndex, 2);
    expect(find.byKey(InstructionsField.warningKey(none.id)), findsOneWidget);
    expect(instructions().submission.phase, SubmissionPhase.idle);
    instructions().setText(none.id, 'Parking at the back.');
    await tester.pump();
    expect(find.byKey(InstructionsField.warningKey(none.id)), findsNothing);
    log(
      '5 PASS: warning on the empty card, feed moved to it, nothing sent; '
      'typing removed the warning',
    );

    // Wait for every photo request of this screen, so only our requests
    // count from here.
    await pumpUntil(
      tester,
      () => [sova, deli, none].every(
        (s) =>
            photos().stateOf(s.id) == null ||
            photos().stateOf(s.id) is! PhotosLoading,
      ),
      reason: 'photos idle',
    );

    // ---- Check 9: partial failure through the rate limit.
    // Fill the current window until 429, then wait for a fresh one.
    var wait = 0;
    for (var i = 0; i < 40; i++) {
      final (status, retry) = await health();
      if (status == 429) {
        wait = retry ?? 60;
        break;
      }
    }
    expect(wait, greaterThan(0), reason: 'no 429 from /health');
    final until = DateTime.now().add(Duration(seconds: wait + 1));
    await pumpUntil(
      tester,
      () => DateTime.now().isAfter(until),
      timeout: Duration(seconds: wait + 5),
      reason: 'fresh window',
    );
    // 29 requests now; create is the 30th; the first notify gets 429.
    for (var i = 0; i < 29; i++) {
      final (status, _) = await health();
      expect(status, 200);
    }
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    final sawBusy = instructions().busy;
    await pumpUntil(tester, () => !instructions().busy, reason: 'first run');
    await tester.pump();
    final sub = instructions().submission;
    expect(sub.routeId, isNotNull, reason: 'route created');
    expect(sub.phase, SubmissionPhase.partiallyNotified);
    expect(instructions().notSentIds, {sova.id, deli.id, none.id});
    expect(find.byKey(InstructionsBannerView.bannerKey), findsOneWidget);
    expect(find.textContaining(sova.name), findsWidgets);
    expect(instructions().readOnly, isTrue);
    expect(instructions().canPop, isFalse);
    final retryIn = instructions().retryInSeconds;
    expect(retryIn, isNotNull);
    expect(find.text(AppStrings.retryIn(retryIn!)), findsOneWidget);
    final visibleNote = find.byKey(
      InstructionsField.notSentKey(
        instructions().stops[instructions().activeIndex].stop.id,
      ),
    );
    expect(visibleNote, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(InstructionsScreen), findsOneWidget);
    log(
      '9 PASS (part 1): route ${sub.routeId} created, first notify got 429; '
      'banner names the stops; "Not sent to the driver" on the card; '
      'read-only; Back blocked; Finish shows "Retry in ${retryIn}s"',
    );

    // ---- Check 8 + 9 (retry): wait out Retry-After, Finish again.
    await pumpUntil(
      tester,
      () => instructions().retryInSeconds == null,
      timeout: Duration(seconds: retryIn + 5),
      reason: 'Retry-After',
    );
    // The button re-enables on the next countdown tick.
    await pumpUntil(
      tester,
      () =>
          tester
              .widget<FinishButtonBar>(find.byType(FinishButtonBar))
              .onPressed !=
          null,
      reason: 'Finish enabled again',
    );
    final routeId = sub.routeId;
    await tester.tap(find.byKey(FinishButtonBar.buttonKey));
    await tester.pump();
    final busyAgain = instructions().busy;
    String state() {
      if (find.byType(InstructionsScreen).evaluate().isEmpty) return 'left';
      final s = instructions().submission;
      return '${s.phase} notSent=${s.notSentIds} retryIn=${instructions().retryInSeconds}';
    }

    await pumpUntil(
      tester,
      () => find.byType(InstructionsScreen).evaluate().isEmpty,
      reason: 'back on Stops (${state()})',
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.routeSent), findsOneWidget);
    expect(selection().selection.isEmpty, isTrue);
    log(
      '8 PASS: spinner (busy=$sawBusy/$busyAgain) during the run; empty Stops '
      'screen with "Route sent to the driver."',
    );
    log(
      '9 PASS (part 2): Finish after Retry-After notified the remaining stops '
      'on the same route $routeId and completed (the server rejects the '
      'first processed notify for stp_1002, so its automatic retry is '
      'implied, not observed)',
    );

    // ---- Check 6 (last stop): removing every stop returns to Stops.
    selection().toggle(sova);
    await tester.pump();
    await continueToInstructions();
    final last = find.byKey(CardHeader.addressKey(sova.id));
    final w = tester.getSize(find.byKey(InstructionsScreen.feedKey)).width;
    await tester.drag(last, Offset(w * 0.8, 0));
    await pumpUntil(
      tester,
      () => find.byType(InstructionsScreen).evaluate().isEmpty,
      reason: 'back on Stops after removing the last stop',
    );
    expect(selection().selection.isEmpty, isTrue);
    log(
      '6 PASS (last stop): removing the only stop returns to Stops with '
      'nothing selected',
    );
  });
}
