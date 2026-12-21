import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/domain/entities/instructions_args.dart';
import 'package:route_builder/domain/entities/selection_mode.dart';
import 'package:route_builder/presentation/providers/selection_provider.dart';

import '../../support/fakes.dart';

void main() {
  late RecordingNavigator nav;
  late SelectionProvider p;
  late int notifications;

  setUp(() {
    nav = RecordingNavigator();
    p = SelectionProvider(nav);
    notifications = 0;
    p.addListener(() => notifications++);
  });

  test('toggle, setMode and remove notify', () {
    p.setMode(SelectionMode.multiStop);
    p.toggle(stop('a', 'Alpha'));
    p.toggle(stop('b', 'Beta'));
    p.remove('a');
    expect(notifications, 4);
    expect(p.selection.items.single.stop.id, 'b');
  });

  test('setMode while selected is ignored (mode locked)', () {
    p.toggle(stop('a', 'Alpha'));
    p.setMode(SelectionMode.multiStop);
    expect(p.selection.mode, SelectionMode.oneStop);
  });

  test('continueToInstructions does nothing when empty', () {
    expect(p.continueToInstructions(), isFalse);
    expect(nav.calls, isEmpty);
  });

  test('continueToInstructions passes saved counts in selection order', () {
    p.setMode(SelectionMode.multiStop);
    p.toggle(stop('b', 'Beta', max: 9));
    p.toggle(stop('a', 'Alpha', max: 9));
    expect(p.savePackages('b', 7), isTrue);
    expect(p.savePackages('a', 99), isFalse, reason: 'above max is rejected');
    expect(p.continueToInstructions(), isTrue);
    expect(nav.calls, hasLength(1));
    expect(nav.calls.single.stops, const [
      RouteStopDraft(stopId: 'b', packages: 7, name: 'Beta'),
      RouteStopDraft(stopId: 'a', packages: 1, name: 'Alpha'),
    ]);
  });

  test('clear empties the selection, keeps the mode and notifies once', () {
    p.setMode(SelectionMode.multiStop);
    p.toggle(stop('a', 'Alpha'));
    p.toggle(stop('b', 'Beta'));
    notifications = 0;
    p.clear();
    expect(p.selection.isEmpty, isTrue);
    expect(p.selection.mode, SelectionMode.multiStop);
    expect(notifications, 1);
    p.clear();
    expect(notifications, 1, reason: 'already empty');
  });

  test('removeStop removes one stop', () {
    p.setMode(SelectionMode.multiStop);
    p.toggle(stop('a', 'Alpha'));
    p.toggle(stop('b', 'Beta'));
    p.removeStop('a');
    expect(p.selection.items.map((s) => s.stop.id), ['b']);
  });
}
