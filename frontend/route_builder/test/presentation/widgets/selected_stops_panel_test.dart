import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/presentation/widgets/mode_switch.dart';
import 'package:route_builder/presentation/widgets/route_header.dart';
import 'package:route_builder/presentation/widgets/selected_stops_panel.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';
import 'package:route_builder/presentation/widgets/stops_search_field.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  testWidgets('hidden with no selection', (tester) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    expect(find.byKey(SelectedStopsPanel.panelKey), findsNothing);
  });

  testWidgets(
    'lists entries without a visible title or count; × syncs list, header and Continue',
    (tester) async {
      final h = await pumpStopsScreen(
        tester,
        InMemoryStopsRepository(stagingStops),
      );
      await tester.tap(find.byKey(ModeSwitch.multiStopKey));
      await tester.pump();
      h.selection.toggle(stagingStops[18]); // Almond Patisserie
      h.selection.toggle(stagingStops[15]); // Roma Pizza (long name)
      h.selection.savePackages('stp_1018', 4);
      await tester.pump();

      final panel = find.byKey(SelectedStopsPanel.panelKey);
      // The design has no visible title or count above the cards.
      expect(find.textContaining('Selected stops'), findsNothing);
      expect(
        find.descendant(of: panel, matching: find.text('2')),
        findsNothing,
      );
      // Screen readers still hear what the strip is and how many it holds.
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(panel),
        isSemantics(label: 'Selected stops, 2'),
      );
      semantics.dispose();
      expect(
        find.descendant(of: panel, matching: find.text('4×')),
        findsOneWidget,
      );
      final longName = tester.widget<Text>(
        find.descendant(of: panel, matching: find.textContaining('Roma Pizza')),
      );
      expect(longName.overflow, TextOverflow.ellipsis);
      expect(textOf(tester, RouteHeader.statsKey), '5 packages');

      await tester.tap(find.byKey(SelectedStopsPanel.removeKey('stp_1018')));
      await tester.pump();
      expect(
        find.byKey(StopRow.badgeKey('stp_1018')),
        findsNothing,
        reason: 'row unselected in the main list',
      );
      expect(find.text('Continue (1 stop)'), findsOneWidget);
      expect(textOf(tester, RouteHeader.statsKey), '1 package');

      await tester.tap(find.byKey(SelectedStopsPanel.removeKey('stp_1015')));
      await tester.pump();
      expect(find.byKey(SelectedStopsPanel.panelKey), findsNothing);
      expect(
        find.byKey(ModeSwitch.multiStopKey),
        findsOneWidget,
        reason: 'back to Default',
      );
    },
  );

  testWidgets(
    'a selected stop not in the current results still shows and can be removed',
    (tester) async {
      final h = await pumpStopsScreen(
        tester,
        InMemoryStopsRepository(stagingStops),
      );
      h.selection.toggle(stagingStops[18]); // Almond Patisserie
      await tester.pump();
      await tester.enterText(find.byKey(StopsSearchField.fieldKey), 'Tal');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(StopRow.rowKey('stp_1018')), findsNothing);
      final panel = find.byKey(SelectedStopsPanel.panelKey);
      expect(
        find.descendant(of: panel, matching: find.text('Almond Patisserie')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(SelectedStopsPanel.removeKey('stp_1018')));
      await tester.pump();
      expect(h.selection.selection.isEmpty, isTrue);
    },
  );
}
