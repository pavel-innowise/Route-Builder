import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:route_builder/core/theme/app_theme.dart';
import 'package:route_builder/core/utils/clock.dart';
import 'package:route_builder/core/utils/idempotency_keys.dart';
import 'package:route_builder/domain/entities/selection_mode.dart';
import 'package:route_builder/domain/entities/stop.dart';
import 'package:route_builder/domain/usecases/create_route.dart';
import 'package:route_builder/domain/usecases/notify_driver.dart';
import 'package:route_builder/domain/usecases/submit_route.dart';
import 'package:route_builder/presentation/providers/instructions_draft_provider.dart';
import 'package:route_builder/presentation/providers/instructions_provider.dart';
import 'package:route_builder/presentation/providers/selection_provider.dart';
import 'package:route_builder/presentation/providers/last_delivery_photos_provider.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/widgets/photo_tile.dart';
import 'package:route_builder/domain/usecases/get_last_delivery_photos.dart';

import 'fakes.dart';

/// Shared session for Instructions tests: a multi-stop selection, the draft
/// and a recording navigator.
class InstructionsSession {
  InstructionsSession(List<Stop> stops, {Map<String, int> packages = const {}})
    : navigator = RecordingNavigator() {
    selection = SelectionProvider(navigator)..setMode(SelectionMode.multiStop);
    for (final s in stops) {
      selection.toggle(s);
      final p = packages[s.id];
      if (p != null) selection.savePackages(s.id, p);
    }
    draft = InstructionsDraftProvider(selection);
  }

  final RecordingNavigator navigator;
  late final SelectionProvider selection;
  late final InstructionsDraftProvider draft;
}

/// Builds an [InstructionsProvider] for [session]. Later phases pass the
/// finish and photo dependencies through [build].
typedef InstructionsBuilder = InstructionsProvider Function(
  InstructionsSession session,
);

InstructionsProvider defaultInstructions(InstructionsSession s) =>
    InstructionsProvider(
      selection: s.selection,
      draft: s.draft,
      navigator: s.navigator,
    );

/// Pumps the Instructions screen on a 390×844 phone (the design frame).
Future<InstructionsProvider> pumpInstructionsScreen(
  WidgetTester tester,
  InstructionsSession session, {
  InstructionsBuilder build = defaultInstructions,
  Size size = const Size(390, 844),
  double textScale = 1.0,
  EdgeInsets padding = const EdgeInsets.only(top: 47, bottom: 34),
  List<SingleChildWidget> extraProviders = const [],
  LastDeliveryPhotosProvider? photos,
  PhotoImageFactory? images,
  bool settle = true,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  tester.view.padding = FakeViewPadding(
    top: padding.top * tester.view.devicePixelRatio,
    bottom: padding.bottom * tester.view.devicePixelRatio,
  );
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final provider = build(session);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider<SelectionProvider>.value(
            value: session.selection,
          ),
          ChangeNotifierProvider<InstructionsDraftProvider>.value(
            value: session.draft,
          ),
          ChangeNotifierProvider<InstructionsProvider>.value(value: provider),
          if (photos != null)
            ChangeNotifierProvider<LastDeliveryPhotosProvider>.value(
              value: photos,
            )
          else
            ChangeNotifierProvider<LastDeliveryPhotosProvider>(
              create: (_) => LastDeliveryPhotosProvider(
                GetLastDeliveryPhotos(FakePhotosRepository()),
              ),
            ),
          Provider<PhotoImageFactory>.value(
            value: images ?? memoryPhotoImages(),
          ),
          ...extraProviders,
        ],
        child: const InstructionsScreen(),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return provider;
}

/// An [InstructionsBuilder] whose Finish runs a real [SubmitRoute] against
/// [repo], with [SequentialKeys] and no real delays.
InstructionsBuilder withSubmit(
  ScriptedRoutesRepository repo, {
  Clock? clock,
  IdempotencyKeys? keys,
}) {
  final c = clock ?? FakeClock(DateTime(2026, 12, 21, 12));
  return (s) => InstructionsProvider(
    selection: s.selection,
    draft: s.draft,
    navigator: s.navigator,
    submitRoute: SubmitRoute(
      createRoute: CreateRoute(repo),
      notifyDriver: NotifyDriver(repo),
      keys: keys ?? SequentialKeys(),
      clock: c,
      delay: (_) async {},
    ),
    clock: c,
  );
}
