import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/delivery_photo.dart';
import 'package:route_builder/domain/entities/photo_tag.dart';
import 'package:route_builder/domain/usecases/get_last_delivery_photos.dart';
import 'package:route_builder/presentation/providers/last_delivery_photos_provider.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/widgets/drop_off_photo_entry.dart';
import 'package:route_builder/presentation/widgets/feed_position_indicator.dart';
import 'package:route_builder/presentation/widgets/finish_button_bar.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';
import 'package:route_builder/presentation/widgets/last_delivery_photos.dart';

import '../support/fakes.dart';
import '../support/instructions_harness.dart';

void main() {
  final a = stagingStops[2];
  final b = stagingStops[8];

  late InstructionsSession session;
  late LastDeliveryPhotosProvider photos;

  setUp(() {
    session = InstructionsSession([a, b]);
    session.draft.setText(a.id, 'Ring twice');
    photos = LastDeliveryPhotosProvider(
      GetLastDeliveryPhotos(
        FakePhotosRepository({
          a.id: [
            Ok([
              DeliveryPhoto(
                id: '1',
                imageUrl: Uri.parse('https://x/1.png'),
                tag: PhotoTag.entrance,
              ),
              const DeliveryPhoto(id: '2', tag: PhotoTag.parking),
              DeliveryPhoto(id: '3', imageUrl: Uri.parse('https://x/3.png')),
            ]),
          ],
        }),
      ),
    );
  });

  testWidgets('indicator reads "Stop i of n"', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, photos: photos);
    expect(
      tester.getSemantics(find.byKey(FeedPositionIndicator.indicatorKey)),
      matchesSemantics(
        label: AppStrings.stopPosition(1, 2),
        isLiveRegion: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('field is labelled with its count', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, photos: photos);
    expect(
      find.bySemanticsLabel(
        RegExp(RegExp.escape(AppStrings.instructionsFieldLabel(10, 200))),
      ),
      findsWidgets,
    );
    handle.dispose();
  });

  testWidgets('photo tiles are images labelled with their tag', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, photos: photos);
    final block = find.byKey(LastDeliveryPhotos.blockKey(a.id));
    for (final label in ['Entrance', 'Parking', AppStrings.photo]) {
      final node = tester.getSemantics(
        find
            .descendant(of: block, matching: find.bySemanticsLabel(label))
            .first,
      );
      expect(node, isSemantics(isImage: true), reason: label);
    }
    handle.dispose();
  });

  testWidgets('cards offer the "Remove from route" action', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, photos: photos);
    final data = tester
        .getSemantics(find.byKey(InstructionsScreen.cardKey(a.id)))
        .getSemanticsData();
    final id = CustomSemanticsAction.getIdentifier(
      const CustomSemanticsAction(label: AppStrings.removeFromRoute),
    );
    expect(data.customSemanticsActionIds, contains(id));
    handle.dispose();
  });

  testWidgets('Finish and the drop-off entry are labelled buttons ≥ 44 px', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, photos: photos);
    expect(
      tester.getSemantics(find.byKey(FinishButtonBar.buttonKey)),
      matchesSemantics(
        label: AppStrings.finishInstructions,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSize(find.byKey(FinishButtonBar.buttonKey)).height,
      greaterThanOrEqualTo(44),
    );
    final entry = find.byKey(DropOffPhotoEntry.entryKey(a.id));
    expect(tester.getSize(entry).height, greaterThanOrEqualTo(44));
    expect(
      tester.getSemantics(entry),
      matchesSemantics(
        label: AppStrings.dropOffPhoto,
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('Clear all is a button that reports whether it is enabled', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, photos: photos);
    final active = tester.getSemantics(
      find.byKey(InstructionsField.clearKey(a.id)),
    );
    expect(active, isSemantics(isButton: true, isEnabled: true));
    final inactive = tester.getSemantics(
      find.byKey(InstructionsField.clearKey(b.id)),
    );
    expect(inactive, isSemantics(isButton: true, isEnabled: false));
    handle.dispose();
  });

  testWidgets('every tappable element has a label', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInstructionsScreen(tester, session, photos: photos);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
