import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/presentation/widgets/alphabet_bar.dart';
import 'package:route_builder/presentation/widgets/mode_switch.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';

import '../support/fakes.dart';
import '../support/pump.dart';

void main() {
  testWidgets('controls expose screen-reader labels and states (T073)', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = await pumpStopsScreen(
      tester,
      InMemoryStopsRepository(stagingStops),
    );
    final almond = stagingStops.firstWhere(
      (s) => s.name == 'Almond Patisserie',
    );

    // Unselected row: name, address, phone.
    expect(
      tester.getSemantics(find.byKey(StopRow.rowKey(almond.id))),
      isSemantics(
        label: 'Almond Patisserie, 77 Bridge St, Northbridge, ${almond.phone}',
        isButton: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );

    // Mode buttons carry title + subtitle and their selected state.
    expect(
      tester.getSemantics(find.byKey(ModeSwitch.oneStopKey)),
      isSemantics(
        label: '${AppStrings.modeOneStop}, ${AppStrings.modeOneStopSubtitle}',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );

    // Letters: active ones are tappable buttons, empty ones are disabled.
    expect(
      tester.getSemantics(find.byKey(AlphabetBar.letterKey('A'))),
      isSemantics(label: 'A', isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.byKey(AlphabetBar.letterKey('H'))),
      isSemantics(label: 'H', isButton: false, hasTapAction: false),
    );

    // Selected row: package count replaces the phone; badge and × are labelled.
    h.selection.toggle(almond);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byKey(StopRow.rowKey(almond.id))),
      isSemantics(
        label: 'Almond Patisserie, 77 Bridge St, Northbridge, 1 package',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      find.bySemanticsLabel('${AppStrings.numberOfPackages}: 1'),
      findsWidgets,
    );
    expect(
      find.bySemanticsLabel('${AppStrings.removeStop} Almond Patisserie'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(AppStrings.continueLabel(1)), findsOneWidget);

    // Popover stepper buttons.
    await tester.tap(find.byKey(StopRow.badgeKey(almond.id)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(AppStrings.increase), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.decrease), findsOneWidget);
    semantics.dispose();
  });
}
