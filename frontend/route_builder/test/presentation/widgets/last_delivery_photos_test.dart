import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/theme/app_theme.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/delivery_photo.dart';
import 'package:route_builder/domain/entities/photo_tag.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/domain/usecases/get_last_delivery_photos.dart';
import 'package:route_builder/presentation/components/striped_placeholder.dart';
import 'package:route_builder/presentation/providers/last_delivery_photos_provider.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';
import 'package:route_builder/presentation/widgets/last_delivery_photos.dart';
import 'package:route_builder/presentation/widgets/photo_tile.dart';

import '../../support/fakes.dart';
import '../../support/instructions_harness.dart';

void main() {
  const id = 'stp_1';
  late FakePhotosRepository repo;
  late LastDeliveryPhotosProvider provider;

  setUp(() {
    repo = FakePhotosRepository();
    provider = LastDeliveryPhotosProvider(GetLastDeliveryPhotos(repo));
  });

  DeliveryPhoto p(String pid, {String? url, PhotoTag? tag}) => DeliveryPhoto(
    id: pid,
    imageUrl: url == null ? null : Uri.parse(url),
    tag: tag,
  );

  Future<void> pump(WidgetTester tester, {double width = 334}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: provider),
              Provider<PhotoImageFactory>.value(value: memoryPhotoImages()),
            ],
            child: Center(
              child: SizedBox(
                width: width,
                child: const LastDeliveryPhotos(stopId: id),
              ),
            ),
          ),
        ),
      ),
    );
    provider.ensureLoaded(id);
    await tester.pump();
  }

  testWidgets('loading: three striped tiles', (tester) async {
    repo.hold = Completer<void>();
    await pump(tester);
    expect(find.byKey(LastDeliveryPhotos.loadingKey(id)), findsOneWidget);
    expect(find.byType(StripedPlaceholder), findsNWidgets(3));
    expect(find.text(AppStrings.photosFromLastDelivery), findsOneWidget);
    repo.hold!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('three equal tiles with label strips', (tester) async {
    repo.script[id] = [
      Ok([
        p('1', url: 'https://x/1.png', tag: PhotoTag.entrance),
        p('2', url: 'https://x/2.png', tag: PhotoTag.parking),
        p('3', url: 'https://x/3.png', tag: PhotoTag.backDoor),
      ]),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Entrance'), findsOneWidget);
    expect(find.text('Parking'), findsOneWidget);
    expect(find.text('Back door'), findsOneWidget);
    const expected = (334 - 12) / 3;
    for (var i = 0; i < 3; i++) {
      final size = tester.getSize(
        find.byKey(LastDeliveryPhotos.tileKey(id, i)),
      );
      expect(size.width, closeTo(expected, 0.01));
      expect(size.height, 60);
    }
    final gap =
        tester.getTopLeft(find.byKey(LastDeliveryPhotos.tileKey(id, 1))).dx -
        tester.getTopRight(find.byKey(LastDeliveryPhotos.tileKey(id, 0))).dx;
    expect(gap, closeTo(6, 0.01));
  });

  testWidgets('no strip for an unknown tag', (tester) async {
    repo.script[id] = [
      Ok([p('1', url: 'https://x/1.png')]),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Entrance'), findsNothing);
    expect(find.byType(PhotoTile), findsOneWidget);
  });

  testWidgets('"no image" tile for a null URL and for a broken image', (
    tester,
  ) async {
    repo.script[id] = [
      Ok([
        p('1', tag: PhotoTag.parking),
        p('2', url: 'https://x/broken.png', tag: PhotoTag.entrance),
      ]),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(NoImageTile.tileKey), findsNWidgets(2));
    expect(find.text('Parking'), findsOneWidget, reason: 'label still shown');
  });

  testWidgets('more than three photos scroll horizontally (FR-013)', (
    tester,
  ) async {
    repo.script[id] = [
      Ok([for (var i = 0; i < 5; i++) p('$i', url: 'https://x/$i.png')]),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    final list = find.descendant(
      of: find.byKey(LastDeliveryPhotos.blockKey(id)),
      matching: find.byType(Scrollable),
    );
    final before = tester.getTopLeft(
      find.byKey(LastDeliveryPhotos.tileKey(id, 2)),
    );
    await tester.drag(list, const Offset(-150, 0));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(
      find.byKey(LastDeliveryPhotos.tileKey(id, 2)),
    );
    expect(after.dx, lessThan(before.dx));
  });

  testWidgets('empty and error texts; Retry reloads', (tester) async {
    repo.script[id] = [
      const Err(ServerFailure(500)),
      Ok([p('1', url: 'https://x/1.png')]),
    ];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.photosFailed), findsOneWidget);
    await tester.tap(find.byKey(LastDeliveryPhotos.retryKey(id)));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoTile), findsOneWidget);

    final other = FakePhotosRepository();
    provider = LastDeliveryPhotosProvider(GetLastDeliveryPhotos(other));
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noPhotos), findsOneWidget);
  });

  testWidgets('a photos failure leaves the field usable', (tester) async {
    final a = stagingStops[2];
    final photos = FakePhotosRepository({
      a.id: [const Err(NetworkFailure())],
    });
    final session = InstructionsSession([a]);
    await pumpInstructionsScreen(
      tester,
      session,
      photos: LastDeliveryPhotosProvider(GetLastDeliveryPhotos(photos)),
    );
    expect(find.text(AppStrings.photosFailed), findsOneWidget);
    await tester.enterText(find.byKey(InstructionsField.fieldKey(a.id)), 'Ok');
    await tester.pump();
    expect(session.draft.textOf(a.id), 'Ok');
  });

  testWidgets('the screen loads photos for the active and next cards only', (
    tester,
  ) async {
    final stops = [stagingStops[2], stagingStops[8], stagingStops[6]];
    final photos = FakePhotosRepository();
    final session = InstructionsSession(stops);
    await pumpInstructionsScreen(
      tester,
      session,
      photos: LastDeliveryPhotosProvider(GetLastDeliveryPhotos(photos)),
    );
    expect(photos.requests, [stops[0].id, stops[1].id]);
  });
}
