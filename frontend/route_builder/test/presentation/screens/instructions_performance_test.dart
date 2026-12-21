import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instruction_card.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';
import 'package:route_builder/presentation/widgets/last_delivery_photos.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  testWidgets('typing rebuilds only the field of its own card', (tester) async {
    final stops = [stagingStops[2], stagingStops[8], stagingStops[6]];
    final session = InstructionsSession(stops);
    await pumpInstructionsScreen(tester, session);
    final field = find.byKey(InstructionsField.fieldKey(stops[0].id));
    await tester.enterText(field, 'R');
    await tester.pump();

    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, builtOnce) =>
        rebuilt.add(element.widget);
    addTearDown(() => debugOnRebuildDirtyWidget = null);

    await tester.enterText(field, 'Ri');
    await tester.pump();

    final fields = rebuilt.whereType<InstructionsField>().toList();
    expect(fields, isNotEmpty);
    expect(fields.map((f) => f.stopId).toSet(), {stops[0].id});
    expect(rebuilt.whereType<InstructionCard>(), isEmpty);
    expect(rebuilt.whereType<LastDeliveryPhotos>(), isEmpty);
    expect(rebuilt.whereType<FinishButtonBar>(), isEmpty);
  });

  testWidgets('pages are built lazily', (tester) async {
    final many = [for (var i = 0; i < 20; i++) stop('stp_${4000 + i}', 'S$i')];
    final session = InstructionsSession(many);
    await pumpInstructionsScreen(tester, session);
    expect(
      find.byType(InstructionCard).evaluate().length,
      lessThan(many.length),
    );
  });
}
