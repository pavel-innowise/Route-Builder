import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/entities/selection.dart';
import 'package:route_builder/domain/entities/selection_mode.dart';
import 'package:route_builder/domain/entities/stop.dart';

const a = Stop(id: 'a', name: 'Alpha', packagesMax: 5);
const b = Stop(id: 'b', name: 'Beta', packagesMax: 3);
const c = Stop(id: 'c', name: 'Gamma');

void main() {
  test('defaults: One stop mode, empty', () {
    const s = Selection();
    expect(s.mode, SelectionMode.oneStop);
    expect(s.isEmpty, isTrue);
    expect(s.totalPackages, 0);
  });

  group('toggle', () {
    test('One stop replaces the current stop', () {
      final s = const Selection().toggle(a).toggle(b);
      expect(s.items.map((e) => e.stop.id), ['b']);
    });
    test('Multi-stop appends in selection order, unique by id', () {
      final s = const Selection(mode: SelectionMode.multiStop)
          .toggle(b)
          .toggle(a)
          .toggle(c);
      expect(s.items.map((e) => e.stop.id), ['b', 'a', 'c']);
      expect(s.count, 3);
    });
    test('toggling a selected stop removes it', () {
      final s = const Selection(mode: SelectionMode.multiStop)
          .toggle(a)
          .toggle(b)
          .toggle(a);
      expect(s.items.map((e) => e.stop.id), ['b']);
    });
    test(
      'a new stop starts at 1, and again at 1 after re-selection (FR-027)',
      () {
        var s = const Selection(mode: SelectionMode.multiStop).toggle(a);
        expect(s.packagesOf('a'), 1);
        s = s.updatePackages('a', 4).toggle(a).toggle(a);
        expect(s.packagesOf('a'), 1);
      },
    );
    test('a fast double tap leaves the stop deselected with no duplicate', () {
      final s = const Selection(mode: SelectionMode.multiStop)
          .toggle(a)
          .toggle(a);
      expect(s.isEmpty, isTrue);
    });
  });

  test('remove on an absent id does nothing', () {
    final s = const Selection().toggle(a);
    expect(identical(s.remove('zzz'), s), isTrue);
  });

  test('derived count and totalPackages', () {
    final s = const Selection(mode: SelectionMode.multiStop)
        .toggle(a)
        .toggle(b)
        .updatePackages('a', 4);
    expect(s.count, 2);
    expect(s.totalPackages, 5);
  });

  group('setMode', () {
    test('allowed while empty', () {
      expect(
        const Selection().setMode(SelectionMode.multiStop).mode,
        SelectionMode.multiStop,
      );
    });
    test('locked while stops are selected', () {
      expect(
        () => const Selection().toggle(a).setMode(SelectionMode.multiStop),
        throwsA(isA<ModeLocked>()),
      );
    });
    test('clear keeps the mode', () {
      final s = const Selection(mode: SelectionMode.multiStop)
          .toggle(a)
          .clear();
      expect(s.isEmpty, isTrue);
      expect(s.mode, SelectionMode.multiStop);
    });
  });

  group('updatePackages (US3)', () {
    final base = const Selection(mode: SelectionMode.multiStop)
        .toggle(a)
        .toggle(b)
        .toggle(c);
    test('updates only the target', () {
      final s = base.updatePackages('a', 5);
      expect(s.packagesOf('a'), 5);
      expect(s.packagesOf('b'), 1);
      expect(s.packagesOf('c'), 1);
    });
    test('below 1 or above a known max is rejected', () {
      expect(
        () => base.updatePackages('a', 0),
        throwsA(isA<InvalidPackageCount>()),
      );
      expect(
        () => base.updatePackages('b', 4),
        throwsA(isA<InvalidPackageCount>()),
      );
    });
    test('unknown max → no upper limit', () {
      expect(base.updatePackages('c', 999).packagesOf('c'), 999);
    });
    test('unselected id is rejected', () {
      expect(
        () => base.updatePackages('zzz', 2),
        throwsA(isA<InvalidPackageCount>()),
      );
    });
  });
}
