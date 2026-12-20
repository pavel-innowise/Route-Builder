import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/entities/instructions_args.dart';
import 'package:route_builder/presentation/widgets/continue_button.dart';
import 'package:route_builder/presentation/widgets/mode_switch.dart';
import 'package:route_builder/presentation/widgets/route_header.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';
import 'package:route_builder/presentation/widgets/stops_tabs.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

const almond = 'stp_1018';
const amber = 'stp_1022';
const ambassador = 'stp_1020';

Future<void> tapRow(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(StopRow.rowKey(id)));
  await tester.pump();
}

void main() {
  testWidgets(
    'Default: mode block visible with One stop active, Continue disabled, Instructions inert',
    (tester) async {
      final h = await pumpStopsScreen(
        tester,
        InMemoryStopsRepository(stagingStops),
      );
      expect(find.byKey(ModeSwitch.oneStopKey), findsOneWidget);
      expect(find.text('One stop'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(find.text('Continue (0 stops)'), findsOneWidget);
      await tester.tap(find.byKey(ContinueButton.buttonKey));
      await tester.tap(find.byKey(StopsTabs.instructionsKey));
      await tester.pump();
      expect(h.navigator.calls, isEmpty);
    },
  );

  testWidgets(
    'tap a row → "1×" pill, mode block hidden, header and Continue update',
    (tester) async {
      await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
      await tapRow(tester, almond);
      expect(find.byKey(StopRow.badgeKey(almond)), findsOneWidget);
      expect(find.text('1×'), findsWidgets);
      expect(find.byKey(ModeSwitch.oneStopKey), findsNothing);
      expect(textOf(tester, RouteHeader.statsKey), '1 package');
      expect(find.text('Continue (1 stop)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(StopRow.rowKey(almond)),
          matching: find.text('020-7946-0171'),
        ),
        findsNothing,
        reason: 'the pill replaces the phone (design)',
      );
    },
  );

  testWidgets('One stop mode replaces the selected stop', (tester) async {
    final h = await pumpStopsScreen(
      tester,
      InMemoryStopsRepository(stagingStops),
    );
    await tapRow(tester, almond);
    await tapRow(tester, amber);
    expect(h.selection.selection.items.map((e) => e.stop.id), [amber]);
    expect(find.byKey(StopRow.badgeKey(almond)), findsNothing);
    expect(find.text('Continue (1 stop)'), findsOneWidget);
  });

  testWidgets(
    'Multi-stop with 3 stops; deselecting the last returns to Default',
    (tester) async {
      final h = await pumpStopsScreen(
        tester,
        InMemoryStopsRepository(stagingStops),
      );
      await tester.tap(find.byKey(ModeSwitch.multiStopKey));
      await tester.pump();
      await tapRow(tester, almond);
      await tapRow(tester, ambassador);
      await tapRow(tester, amber);
      expect(find.text('Continue (3 stops)'), findsOneWidget);
      expect(textOf(tester, RouteHeader.statsKey), '3 packages');

      await tapRow(tester, almond);
      await tapRow(tester, ambassador);
      await tapRow(tester, amber);
      expect(h.selection.selection.isEmpty, isTrue);
      expect(
        find.byKey(ModeSwitch.multiStopKey),
        findsOneWidget,
        reason: 'mode block back',
      );
      expect(find.text('Continue (0 stops)'), findsOneWidget);
      expect(textOf(tester, RouteHeader.statsKey), contains('| 24 stops'));
    },
  );

  testWidgets('Continue and the Instructions tab hand off the same args', (
    tester,
  ) async {
    final h = await pumpStopsScreen(
      tester,
      InMemoryStopsRepository(stagingStops),
    );
    await tester.tap(find.byKey(ModeSwitch.multiStopKey));
    await tester.pump();
    await tapRow(tester, amber);
    await tapRow(tester, almond);
    await tester.tap(find.byKey(ContinueButton.buttonKey));
    await tester.tap(find.byKey(StopsTabs.instructionsKey));
    await tester.pump();
    expect(h.navigator.calls, hasLength(2));
    const expected = [
      RouteStopDraft(stopId: amber, packages: 1, name: 'Amber Wine Bar'),
      RouteStopDraft(stopId: almond, packages: 1, name: 'Almond Patisserie'),
    ];
    expect(h.navigator.calls[0].stops, expected);
    expect(h.navigator.calls[1].stops, expected);
  });

  testWidgets('a fast double tap leaves the row deselected with no duplicate', (
    tester,
  ) async {
    final h = await pumpStopsScreen(
      tester,
      InMemoryStopsRepository(stagingStops),
    );
    await tester.tap(find.byKey(ModeSwitch.multiStopKey));
    await tester.pump();
    await tester.tap(find.byKey(StopRow.rowKey(almond)));
    await tester.tap(find.byKey(StopRow.rowKey(almond)));
    await tester.pump();
    expect(h.selection.selection.isEmpty, isTrue);
  });
}
