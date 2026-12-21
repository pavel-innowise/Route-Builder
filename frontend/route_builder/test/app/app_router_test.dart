import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:route_builder/app/app.dart';
import 'package:route_builder/app/router/app_router.dart';
import 'package:route_builder/core/theme/app_theme.dart';
import 'package:route_builder/domain/entities/instructions_args.dart';
import 'package:route_builder/domain/entities/selection_mode.dart';
import 'package:route_builder/domain/usecases/get_stops_page.dart';
import 'package:route_builder/presentation/navigation/app_navigator.dart';
import 'package:route_builder/presentation/providers/instructions_draft_provider.dart';
import 'package:route_builder/presentation/providers/instructions_provider.dart';
import 'package:route_builder/presentation/providers/last_delivery_photos_provider.dart';
import 'package:route_builder/domain/usecases/get_last_delivery_photos.dart';
import 'package:route_builder/presentation/providers/selection_provider.dart';
import 'package:route_builder/presentation/providers/stops_provider.dart';
import 'package:route_builder/presentation/screens/instructions_screen.dart';
import 'package:route_builder/presentation/screens/stops_screen.dart';

import '../support/fakes.dart';

void main() {
  late GoRouter router;
  late AppNavigator navigator;
  late RouteSession session;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize =
        const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    final repo = InMemoryStopsRepository(stagingStops.take(5).toList());
    late ProvidersFactory factory;
    factory = (
      stops: () => StopsProvider(
        GetStopsPage(repo),
        clock: FakeClock(DateTime(2026, 12, 21)),
      ),
      selection: () => SelectionProvider(navigator),
      draft: (selection) => InstructionsDraftProvider(selection),
      instructions: (selection, draft) => InstructionsProvider(
        selection: selection,
        draft: draft,
        navigator: navigator,
      ),
      photos: () => LastDeliveryPhotosProvider(
        GetLastDeliveryPhotos(FakePhotosRepository()),
      ),
      photoImages: memoryPhotoImages(),
    );
    session = RouteSession(factory);
    router = createAppRouter(factory, session: session);
    navigator = GoRouterAppNavigator(router, appMessengerKey);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildAppTheme(),
        scaffoldMessengerKey: appMessengerKey,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('one SelectionProvider is shared by Stops and Instructions', (
    tester,
  ) async {
    await pumpApp(tester);
    final onStops = tester
        .element(find.byType(StopsScreen))
        .read<SelectionProvider>();
    expect(identical(onStops, session.selection), isTrue);

    onStops
      ..setMode(SelectionMode.multiStop)
      ..toggle(stagingStops[0])
      ..toggle(stagingStops[2]);
    expect(onStops.continueToInstructions(), isTrue);
    await tester.pumpAndSettle();

    final screen = tester.element(find.byType(InstructionsScreen));
    expect(identical(screen.read<SelectionProvider>(), onStops), isTrue);
    expect(
      identical(screen.read<InstructionsDraftProvider>(), session.draft),
      isTrue,
    );
  });

  testWidgets('Back returns to Stops with the selection intact', (
    tester,
  ) async {
    await pumpApp(tester);
    session.selection
      ..setMode(SelectionMode.multiStop)
      ..toggle(stagingStops[1]);
    session.selection.savePackages(stagingStops[1].id, 3);
    session.selection.continueToInstructions();
    await tester.pumpAndSettle();
    expect(find.byType(InstructionsScreen), findsOneWidget);

    navigator.backToStops();
    await tester.pumpAndSettle();
    expect(find.byType(StopsScreen), findsOneWidget);
    expect(session.selection.selection.packagesOf(stagingStops[1].id), 3);
  });

  testWidgets('/instructions with an empty selection redirects to /stops', (
    tester,
  ) async {
    await pumpApp(tester);
    router.pushNamed(
      AppRoutes.instructions,
      extra: InstructionsArgs([
        const RouteStopDraft(stopId: 'x', packages: 1, name: 'X'),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InstructionsScreen), findsNothing);
    expect(find.byType(StopsScreen), findsOneWidget);
  });

  testWidgets('showMessage shows a snack bar', (tester) async {
    await pumpApp(tester);
    navigator.showMessage('Hello');
    await tester.pump();
    expect(find.text('Hello'), findsOneWidget);
  });
}
