import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/presentation/screens/stops_screen.dart';
import 'package:route_builder/presentation/widgets/alphabet_bar.dart';
import 'package:route_builder/presentation/widgets/route_header.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';
import 'package:route_builder/presentation/widgets/stops_error_state.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  testWidgets('loading: spinner and no header figures (never 0 | 0)', (
    tester,
  ) async {
    final repo = ManualStopsRepository();
    await pumpStopsScreen(tester, repo, settle: false);
    expect(find.byKey(StopsScreen.loadingKey), findsOneWidget);
    expect(find.byKey(RouteHeader.statsKey), findsNothing);
    expect(find.textContaining('0 packages'), findsNothing);
    repo.last.succeed([]);
    await tester.pumpAndSettle();
  });

  testWidgets('Default header: mark, route name, "{p} packages | {s} stops"', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    expect(find.bySemanticsLabel('Route Builder'), findsOneWidget);
    expect(
      textOf(tester, RouteHeader.titleKey),
      'Morning route — Central area',
    );
    // Σ packages_max of loaded stops (unknown = 0); 24 unique stops, not total 25.
    final expected = stagingStops.fold<int>(
      0,
      (s, e) => s + (e.packagesMax ?? 0),
    );
    expect(
      textOf(tester, RouteHeader.statsKey),
      '$expected packages | 24 stops',
    );
  });

  testWidgets('unselected rows show avatar initials, name, address and phone', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    final row = find.byKey(
      StopRow.rowKey('stp_1018'),
    ); // Almond Patisserie, first A–Z
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('AP')), findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('Almond Patisserie')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.text('77 Bridge St, Northbridge'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('020-7946-0171')),
      findsOneWidget,
    );
    expect(
      find.text('A'),
      findsWidgets,
      reason: 'group header + alphabet letter',
    );
  });

  testWidgets(
    'row without phone leaves it out; long name is cut off with an ellipsis',
    (tester) async {
      await pumpStopsScreen(
        tester,
        InMemoryStopsRepository([
          stop(
            'a',
            'Roma Pizza — Central Bus Station branch, 6th floor, next to the north elevator',
            phone: null,
          ),
        ]),
      );
      final row = find.byKey(StopRow.rowKey('a'));
      final name = tester.widget<Text>(
        find.descendant(of: row, matching: find.textContaining('Roma Pizza')),
      );
      expect(name.overflow, TextOverflow.ellipsis);
      expect(name.maxLines, 1);
      expect(
        find.descendant(of: row, matching: find.textContaining('020')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('full-screen error with retry that reloads', (tester) async {
    final repo = InMemoryStopsRepository(stagingStops)
      ..nextFailure = const ServerFailure(500);
    await pumpStopsScreen(tester, repo);
    expect(find.byKey(StopsErrorState.errorKey), findsOneWidget);
    expect(find.text('Something went wrong on the server.'), findsOneWidget);
    await tester.tap(find.byKey(StopsErrorState.retryKey));
    await tester.pumpAndSettle();
    expect(find.byKey(StopsErrorState.errorKey), findsNothing);
    expect(find.byKey(StopRow.rowKey('stp_1018')), findsOneWidget);
  });

  testWidgets('429 shows a disabled countdown until Retry-After passes', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 12, 20, 12));
    final repo = InMemoryStopsRepository(stagingStops)
      ..nextFailure = const RateLimitedFailure(Duration(seconds: 3));
    await pumpStopsScreen(tester, repo, clock: clock, settle: false);
    await tester.pump();
    expect(find.text('Retry in 3s'), findsOneWidget);
    await tester.tap(find.byKey(StopsErrorState.retryKey));
    await tester.pump();
    expect(repo.queries, hasLength(1), reason: 'disabled during the wait');
    clock.current = clock.current.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.byKey(StopsErrorState.retryKey));
    await tester.pumpAndSettle();
    expect(repo.queries, hasLength(2));
  });

  testWidgets('end-of-list loading indicator and inline retry', (tester) async {
    final repo = ManualStopsRepository();
    final h = await pumpStopsScreen(tester, repo, settle: false);
    repo.last.succeed([
      for (var i = 0; i < 50; i++)
        stop('s$i', 'Name ${i.toString().padLeft(2, '0')}'),
    ]);
    await tester.pump();
    await tester.pump();
    // Scroll to the end to trigger the next page.
    await tester.drag(find.byKey(StopsScreen.listKey), const Offset(0, -6000));
    await tester.pump();
    expect(h.stops.isLoadingMore, isTrue);
    await tester.drag(find.byKey(StopsScreen.listKey), const Offset(0, -6000));
    await tester.pump();
    expect(find.byKey(StopsScreen.loadMoreProgressKey), findsOneWidget);
    repo.last.fail(const NetworkFailure());
    await tester.pump();
    await tester.pump();
    expect(find.byKey(StopsScreen.loadMoreRetryKey), findsOneWidget);
    expect(h.stops.stops, hasLength(50), reason: 'loaded stops are kept');
    await tester.ensureVisible(find.byKey(StopsScreen.loadMoreRetryKey));
    await tester.pump();
    await tester.tap(find.byKey(StopsScreen.loadMoreRetryKey));
    await tester.pump();
    expect(repo.calls, hasLength(3));
    repo.last.succeed([stop('z', 'Zed')]);
    await tester.pumpAndSettle();
    expect(find.byKey(StopsScreen.loadMoreRetryKey), findsNothing);
    expect(h.stops.stops, hasLength(51));
  });

  testWidgets('an alphabet jump never loads the next page (T082, FR-039)', (
    tester,
  ) async {
    final repo = ManualStopsRepository();
    final h = await pumpStopsScreen(tester, repo, settle: false);
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    repo.last.succeed([
      for (var i = 0; i < 50; i++)
        stop('s$i', '${letters[i % 26]} stop ${i.toString().padLeft(2, '0')}'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(repo.calls, hasLength(1));
    await tester.tap(find.byKey(AlphabetBar.letterKey('Z')));
    await tester.pump();
    await tester.pump();
    expect(repo.calls, hasLength(1), reason: 'the jump must not page');
    expect(h.stops.isLoadingMore, isFalse);
    // A normal scroll near the end still loads more.
    await tester.drag(find.byKey(StopsScreen.listKey), const Offset(0, -300));
    await tester.pump();
    expect(repo.calls, hasLength(2));
  });
}
