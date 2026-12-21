import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/presentation/components/dashed_border.dart';
import 'package:route_builder/presentation/widgets/drop_off_photo_entry.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  final a = stagingStops[2];

  testWidgets('camera icon, label and chevron in a 50 px dashed row', (
    tester,
  ) async {
    final session = InstructionsSession([a]);
    await pumpInstructionsScreen(tester, session);
    final entry = find.byKey(DropOffPhotoEntry.entryKey(a.id));
    expect(entry, findsOneWidget);
    expect(tester.getSize(entry).height, 50);
    expect(
      find.descendant(of: entry, matching: find.byType(DashedBorder)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: entry,
        matching: find.byIcon(Icons.photo_camera_outlined),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: entry, matching: find.byIcon(Icons.chevron_right)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: entry, matching: find.text(AppStrings.dropOffPhoto)),
      findsOneWidget,
    );
  });

  testWidgets('tapping shows the coming-soon message and changes nothing', (
    tester,
  ) async {
    final session = InstructionsSession([a]);
    session.draft.setText(a.id, 'Kept');
    final provider = await pumpInstructionsScreen(tester, session);
    var changes = 0;
    provider.addListener(() => changes++);
    session.draft.addListener(() => changes++);

    await tester.tap(find.byKey(DropOffPhotoEntry.entryKey(a.id)));
    await tester.pump();
    expect(session.navigator.messages, [AppStrings.dropOffComingSoon]);
    expect(changes, 0);
    expect(session.draft.textOf(a.id), 'Kept');
    expect(session.navigator.backToStopsCalls, 0);
  });
}
