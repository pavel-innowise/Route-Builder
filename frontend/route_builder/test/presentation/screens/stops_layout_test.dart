import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/presentation/widgets/continue_button.dart';
import 'package:route_builder/presentation/widgets/mode_switch.dart';
import 'package:route_builder/presentation/widgets/selected_stops_panel.dart';
import 'package:route_builder/presentation/widgets/stops_search_field.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  const sizes = <String, Size>{
    'small 320×568': Size(320, 568),
    'large 430×932': Size(430, 932),
  };
  const scales = <double>[1.0, 1.3, 2.0];

  for (final entry in sizes.entries) {
    for (final scale in scales) {
      testWidgets(
        '${entry.key} at text scale $scale renders without overflow',
        (tester) async {
          final h = await pumpStopsScreen(
            tester,
            InMemoryStopsRepository(stagingStops),
            size: entry.value,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.byKey(ModeSwitch.multiStopKey));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(ModeSwitch.multiStopKey));
          await tester.pump();
          h.selection
            ..toggle(stagingStops[18])
            ..toggle(stagingStops[15])
            ..toggle(stagingStops[2]);
          await tester.pump();
          expect(find.byKey(SelectedStopsPanel.panelKey), findsOneWidget);
          expect(h.selection.selection.items, hasLength(3));
          // The list keeps a usable area even with the panel open.
          expect(
            tester.getSize(find.byType(CustomScrollView)).height,
            greaterThan(60),
          );
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -400),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('safe areas: content clears the notch and home indicator', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    final continueRect = tester.getRect(find.byKey(ContinueButton.buttonKey));
    expect(continueRect.bottom, lessThanOrEqualTo(844 - 34));
    final mark = tester.getRect(find.bySemanticsLabel('Route Builder'));
    expect(mark.top, greaterThanOrEqualTo(47));
  });

  testWidgets('keyboard open while searching keeps Continue reachable', (
    tester,
  ) async {
    final h = await pumpStopsScreen(
      tester,
      InMemoryStopsRepository(stagingStops),
    );
    h.selection.toggle(stagingStops[18]);
    await tester.pump();
    await tester.showKeyboard(find.byKey(StopsSearchField.fieldKey));
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    final continueRect = tester.getRect(find.byKey(ContinueButton.buttonKey));
    expect(continueRect.bottom, lessThanOrEqualTo(844 - 300));
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
  });
}
