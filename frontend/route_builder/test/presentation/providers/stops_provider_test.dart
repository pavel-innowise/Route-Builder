import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/domain/usecases/get_stops_page.dart';
import 'package:route_builder/presentation/providers/stops_provider.dart';

import '../../support/fakes.dart';

void main() {
  late ManualStopsRepository repo;
  late FakeClock clock;

  StopsProvider build() => StopsProvider(
    GetStopsPage(repo),
    clock: clock,
    debounce: const Duration(milliseconds: 350),
  );

  setUp(() {
    repo = ManualStopsRepository();
    clock = FakeClock(DateTime(2026, 12, 20, 12));
  });

  group('browsing page by page', () {
    test('first load → loading then ready, sorted, totals per R4', () async {
      final p = build();
      final f = p.loadFirstPage();
      expect(p.status, StopsStatus.loading);
      expect(p.browseTotals, isNull, reason: 'no zero figures while loading');
      repo.last.succeed([
        stop('b', 'beta', max: 3),
        stop('a', 'Alpha', max: null),
        stop('c', '24/7', max: 2),
      ], total: 4);
      await f;
      expect(p.status, StopsStatus.ready);
      expect(p.stops.map((s) => s.id), ['a', 'b', 'c']);
      expect(
        p.browseTotals,
        const BrowseTotals(packages: 5, stops: 3),
        reason: 'end reached → unique count, not total',
      );
      expect(repo.last.page, 1);
      expect(repo.last.query, isNull);
    });

    test('empty and error first pages', () async {
      final p = build();
      var f = p.loadFirstPage();
      repo.last.succeed([]);
      await f;
      expect(p.status, StopsStatus.empty);

      f = p.loadFirstPage();
      repo.last.fail(const ServerFailure(500));
      await f;
      expect(p.status, StopsStatus.error);
      expect(p.failure, isA<ServerFailure>());
    });

    test(
      'loads more, removes the repeated item (D5), stops at a short page',
      () async {
        final p = build();
        final page1 = [
          for (var i = 0; i < 50; i++)
            stop('s$i', 'Name ${i.toString().padLeft(2, '0')}'),
        ];
        var f = p.loadFirstPage();
        repo.last.succeed(page1, total: 61);
        await f;
        expect(p.reachedEnd, isFalse);
        expect(
          p.browseTotals!.stops,
          61,
          reason: 'provisional backend total before the end',
        );

        f = p.loadMore();
        expect(p.isLoadingMore, isTrue);
        final second = p.loadMore(); // only one request in flight
        expect(repo.calls, hasLength(2));
        repo.last.succeed([
          page1.last,
          for (var i = 50; i < 60; i++) stop('s$i', 'Name $i'),
        ]);
        await f;
        await second;
        expect(repo.calls[1].page, 2);
        expect(p.stops, hasLength(60));
        expect(p.reachedEnd, isTrue);
        expect(
          p.browseTotals!.stops,
          60,
          reason: 'exact count once the end is reached',
        );

        await p.loadMore();
        expect(repo.calls, hasLength(2), reason: 'no request after the end');
      },
    );

    test('a page with nothing new ends paging (no endless loop)', () async {
      final p = build();
      final page1 = [for (var i = 0; i < 50; i++) stop('s$i', 'N$i')];
      var f = p.loadFirstPage();
      repo.last.succeed(page1);
      await f;
      f = p.loadMore();
      repo.last.succeed(page1, isLast: false);
      await f;
      expect(p.reachedEnd, isTrue);
    });

    test(
      'later-page failure keeps loaded stops and offers inline retry',
      () async {
        final p = build();
        final page1 = [for (var i = 0; i < 50; i++) stop('s$i', 'N$i')];
        var f = p.loadFirstPage();
        repo.last.succeed(page1);
        await f;
        f = p.loadMore();
        repo.last.fail(const NetworkFailure());
        await f;
        expect(p.stops, hasLength(50));
        expect(p.status, StopsStatus.ready);
        expect(p.loadMoreFailure, isA<NetworkFailure>());

        await p.loadMore();
        expect(
          repo.calls,
          hasLength(2),
          reason: 'automatic load-more pauses after a failure',
        );

        f = p.retry();
        expect(repo.calls, hasLength(3));
        repo.last.succeed([stop('z', 'Zed')]);
        await f;
        expect(p.loadMoreFailure, isNull);
        expect(p.stops, hasLength(51));
      },
    );

    test('429 sets a retry window; retry is ignored until it passes', () {
      fakeAsync((async) {
        final p = build();
        p.loadFirstPage();
        repo.last.fail(const RateLimitedFailure(Duration(seconds: 5)));
        async.flushMicrotasks();
        expect(p.status, StopsStatus.error);
        expect(
          p.retryAvailableAt,
          clock.current.add(const Duration(seconds: 5)),
        );
        expect(p.canRetryNow, isFalse);
        p.retry();
        expect(repo.calls, hasLength(1));

        var notified = false;
        p.addListener(() => notified = true);
        clock.current = clock.current.add(const Duration(seconds: 5));
        async.elapse(const Duration(seconds: 5));
        expect(
          notified,
          isTrue,
          reason: 'UI re-enables Retry when the window passes',
        );
        expect(p.canRetryNow, isTrue);
        p.retry();
        expect(repo.calls, hasLength(2));
      });
    });
  });

  group('search (US2)', () {
    test('a fast burst sends one request with the trimmed, unchanged query (SC-004)', () {
      fakeAsync((async) {
        final p = build();
        p.loadFirstPage();
        repo.last.succeed([stop('a', 'Alpha')]);
        async.flushMicrotasks();

        const typed = '  King St ';
        for (var i = 1; i <= typed.length; i++) {
          p.onQueryChanged(typed.substring(0, i));
          async.elapse(const Duration(milliseconds: 80));
        }
        expect(repo.calls, hasLength(1), reason: 'still debouncing');
        expect(p.isSearchActive, isTrue);
        async.elapse(const Duration(milliseconds: 350));
        expect(repo.calls, hasLength(2));
        expect(repo.last.query, 'King St');
        expect(p.activeQuery, 'King St');
      });
    });

    test('a failed search shows the error; Retry runs the same query (T080, FR-044)', () {
      fakeAsync((async) {
        final p = build();
        p.loadFirstPage();
        repo.last.succeed([stop('a', 'Alpha'), stop('t', 'Tal Optic')]);
        async.flushMicrotasks();

        p.onQueryChanged('Tal');
        async.elapse(const Duration(milliseconds: 350));
        repo.last.fail(const ServerFailure(500));
        async.flushMicrotasks();
        expect(p.status, StopsStatus.error);
        expect(p.failure, isA<ServerFailure>());
        expect(p.activeQuery, 'Tal');

        p.retry();
        async.flushMicrotasks();
        expect(
          repo.last.query,
          'Tal',
          reason: 'Retry re-runs the active query',
        );
        repo.last.succeed([stop('t', 'Tal Optic')]);
        async.flushMicrotasks();
        expect(p.status, StopsStatus.ready);
        expect(p.stops.map((s) => s.id), ['t']);
      });
    });

    test('letter case is kept', () {
      fakeAsync((async) {
        final p = build();
        p.onQueryChanged('sov');
        async.elapse(const Duration(milliseconds: 350));
        expect(repo.last.query, 'sov');
      });
    });

    test(
      'whitespace-only → browse without debounce; clearing restores the list',
      () {
        fakeAsync((async) {
          final p = build();
          p.loadFirstPage();
          repo.last.succeed([
            stop('a', 'Alpha', max: 4),
            stop('b', 'Beta', max: 6),
          ]);
          async.flushMicrotasks();
          final totals = p.browseTotals;

          p.onQueryChanged('   ');
          expect(
            repo.calls,
            hasLength(1),
            reason: 'whitespace-only equals the active (empty) query',
          );

          p.onQueryChanged('Al');
          async.elapse(const Duration(milliseconds: 350));
          repo.last.succeed([stop('a', 'Alpha', max: 4)]);
          async.flushMicrotasks();
          expect(p.stops, hasLength(1));
          expect(
            p.browseTotals,
            totals,
            reason: 'search results never change the Default totals',
          );

          p.clearQuery();
          expect(
            repo.calls,
            hasLength(3),
            reason: 'clearing skips the debounce',
          );
          expect(repo.last.query, isNull);
          repo.last.succeed([
            stop('a', 'Alpha', max: 4),
            stop('b', 'Beta', max: 6),
          ]);
          async.flushMicrotasks();
          expect(p.stops, hasLength(2));
          expect(p.activeQuery, '');
        });
      },
    );

    test('a stale response arriving late is ignored and the old request is cancelled (SC-005)', () {
      fakeAsync((async) {
        final p = build();
        p.onQueryChanged('Ta');
        async.elapse(const Duration(milliseconds: 350));
        final older = repo.last;
        p.onQueryChanged('Tal');
        async.elapse(const Duration(milliseconds: 350));
        final newer = repo.last;
        expect(older.cancel!.isCancelled, isTrue);

        newer.succeed([stop('t', 'Tal Optic')]);
        async.flushMicrotasks();
        older.succeed([stop('x', 'Taylor & Sons'), stop('t', 'Tal Optic')]);
        async.flushMicrotasks();
        expect(p.stops.map((s) => s.id), ['t']);
        expect(p.activeQuery, 'Tal');
      });
    });

    test(
      'search keeps previous results visible while active, then shows empty',
      () {
        fakeAsync((async) {
          final p = build();
          p.loadFirstPage();
          repo.last.succeed([stop('a', 'Alpha')]);
          async.flushMicrotasks();
          p.onQueryChanged('xyz');
          async.elapse(const Duration(milliseconds: 350));
          expect(p.status, StopsStatus.ready);
          expect(p.isSearchActive, isTrue);
          expect(p.stops, hasLength(1));
          repo.last.succeed([]);
          async.flushMicrotasks();
          expect(p.isSearchEmpty, isTrue);
          expect(p.isSearchActive, isFalse);
        });
      },
    );

    test('paging resets per query', () {
      fakeAsync((async) {
        final p = build();
        p.loadFirstPage();
        repo.last.succeed([for (var i = 0; i < 50; i++) stop('s$i', 'N$i')]);
        async.flushMicrotasks();
        p.onQueryChanged('N1');
        async.elapse(const Duration(milliseconds: 350));
        expect(repo.last.page, 1);
        repo.last.succeed([stop('s1', 'N1')]);
        async.flushMicrotasks();
        expect(p.stops, hasLength(1));
        expect(p.reachedEnd, isTrue);
      });
    });
  });

  group('alphabet letters (US5)', () {
    test(
      'active letters and first index come from the sorted loaded stops',
      () async {
        final p = build();
        var f = p.loadFirstPage();
        final page1 = [
          stop('1', 'Zen'),
          stop('2', 'apple'),
          stop('3', '24/7'),
          stop('4', 'Avocado'),
          for (var i = 0; i < 46; i++) stop('m$i', 'Mango $i'),
        ];
        repo.last.succeed(page1);
        await f;
        expect(p.activeLetters, {'A', 'M', 'Z'});
        expect(p.firstIndexOfLetter['A'], 0);
        expect(p.firstIndexOfLetter['Z'], 48);
        expect(p.activeLetters.contains('#'), isFalse);

        f = p.loadMore();
        repo.last.succeed([stop('b', 'Banana')]);
        await f;
        expect(p.activeLetters, {
          'A',
          'B',
          'M',
          'Z',
        }, reason: 'letters update after a later page merges in');
      },
    );

    test('during a search only results count; no results → no letters', () {
      fakeAsync((async) {
        final p = build();
        p.loadFirstPage();
        repo.last.succeed([stop('a', 'Alpha'), stop('t', 'Tal Optic')]);
        async.flushMicrotasks();
        p.onQueryChanged('Tal');
        async.elapse(const Duration(milliseconds: 350));
        repo.last.succeed([stop('t', 'Tal Optic')]);
        async.flushMicrotasks();
        expect(p.activeLetters, {'T'});
        p.onQueryChanged('zzz');
        async.elapse(const Duration(milliseconds: 350));
        repo.last.succeed([]);
        async.flushMicrotasks();
        expect(p.activeLetters, isEmpty);
        expect(p.firstIndexOfLetter, isEmpty);
      });
    });
  });
}
