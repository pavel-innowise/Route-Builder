import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/presentation/widgets/package_popover.dart';
import 'package:route_builder/presentation/widgets/route_header.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

const almond = 'stp_1018'; // packages_max 8

Future<StopsHarness> openPopover(WidgetTester tester) async {
  final h = await pumpStopsScreen(
    tester,
    InMemoryStopsRepository(stagingStops),
  );
  await tester.tap(find.byKey(StopRow.rowKey(almond)));
  await tester.pump();
  await tester.tap(find.byKey(StopRow.badgeKey(almond)));
  await tester.pumpAndSettle();
  return h;
}

void main() {
  testWidgets(
    'badge opens the popover with name, address, label, value, −/+ and Save',
    (tester) async {
      await openPopover(tester);
      expect(find.byKey(PackagePopover.popoverKey), findsOneWidget);
      expect(find.text('Number of packages'), findsOneWidget);
      expect(textOf(tester, PackagePopover.valueKey), '1');
      expect(find.byKey(PackagePopover.minusKey), findsOneWidget);
      expect(find.byKey(PackagePopover.plusKey), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(
        find.text('Almond Patisserie'),
        findsNWidgets(3),
        reason: 'list row + lifted row copy + selected-panel card',
      );
      expect(find.text('77 Bridge St, Northbridge'), findsNWidgets(2));
    },
  );

  testWidgets(
    'changes before Save do not touch the header or row; Save commits and closes',
    (tester) async {
      final h = await openPopover(tester);
      await tester.tap(find.byKey(PackagePopover.plusKey));
      await tester.tap(find.byKey(PackagePopover.plusKey));
      await tester.pump();
      expect(textOf(tester, PackagePopover.valueKey), '3');
      expect(textOf(tester, RouteHeader.statsKey), '1 package');
      expect(h.selection.selection.packagesOf(almond), 1);

      await tester.tap(find.byKey(PackagePopover.saveKey));
      await tester.pumpAndSettle();
      expect(find.byKey(PackagePopover.popoverKey), findsNothing);
      expect(h.selection.selection.packagesOf(almond), 3);
      expect(textOf(tester, RouteHeader.statsKey), '3 packages');
      expect(
        find.descendant(
          of: find.byKey(StopRow.rowKey(almond)),
          matching: find.text('3×'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('− is disabled at 1 and + at packages_max', (tester) async {
    final h = await openPopover(tester);
    await tester.tap(find.byKey(PackagePopover.minusKey));
    await tester.pump();
    expect(textOf(tester, PackagePopover.valueKey), '1');
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byKey(PackagePopover.plusKey));
    }
    await tester.pump();
    expect(textOf(tester, PackagePopover.valueKey), '8');
    await tester.tap(find.byKey(PackagePopover.saveKey));
    await tester.pumpAndSettle();
    expect(h.selection.selection.packagesOf(almond), 8);
  });

  testWidgets('tapping outside discards the change', (tester) async {
    final h = await openPopover(tester);
    await tester.tap(find.byKey(PackagePopover.plusKey));
    await tester.pump();
    await tester.tapAt(const Offset(370, 820));
    await tester.pumpAndSettle();
    expect(find.byKey(PackagePopover.popoverKey), findsNothing);
    expect(h.selection.selection.packagesOf(almond), 1);
  });

  testWidgets('deselecting the stop while open closes the popover', (
    tester,
  ) async {
    final h = await openPopover(tester);
    h.selection.remove(almond);
    await tester.pumpAndSettle();
    expect(find.byKey(PackagePopover.popoverKey), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
