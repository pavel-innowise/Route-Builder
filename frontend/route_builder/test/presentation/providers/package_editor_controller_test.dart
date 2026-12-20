import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/presentation/providers/package_editor_controller.dart';

void main() {
  test('draft starts at the saved value; − disabled at 1', () {
    final c = PackageEditorController(initial: 1, max: 5);
    expect(c.draft, 1);
    expect(c.canDecrement, isFalse);
    c.decrement();
    expect(c.draft, 1);
  });

  test('+ disabled at the max; never goes past it', () {
    final c = PackageEditorController(initial: 4, max: 5);
    c.increment();
    expect(c.draft, 5);
    expect(c.canIncrement, isFalse);
    c.increment();
    expect(c.draft, 5);
    c.decrement();
    expect(c.draft, 4);
  });

  test('unknown max → no upper limit', () {
    final c = PackageEditorController(initial: 30);
    c.increment();
    expect(c.draft, 31);
    expect(c.canIncrement, isTrue);
  });

  test('notifies on change only', () {
    final c = PackageEditorController(initial: 1, max: 2);
    var n = 0;
    c.addListener(() => n++);
    c.decrement();
    c.increment();
    c.increment();
    expect(n, 1);
  });
}
