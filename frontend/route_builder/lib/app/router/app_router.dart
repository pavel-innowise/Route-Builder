import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/instructions_args.dart';
import '../../presentation/components/app_snack_bar.dart';
import '../../presentation/navigation/app_navigator.dart';
import '../../presentation/providers/instructions_draft_provider.dart';
import '../../presentation/providers/instructions_provider.dart';
import '../../presentation/providers/last_delivery_photos_provider.dart';
import '../../presentation/providers/selection_provider.dart';
import '../../presentation/providers/stops_provider.dart';
import '../../presentation/screens/instructions_screen.dart';
import '../../presentation/screens/stops_screen.dart';
import '../../presentation/widgets/photo_tile.dart';

abstract final class AppRoutes {
  static const String stops = 'stops';
  static const String stopsPath = '/stops';
  static const String instructions = 'instructions';
  static const String instructionsPath = '/instructions';
}

typedef ProvidersFactory = ({
  StopsProvider Function() stops,
  SelectionProvider Function() selection,
  InstructionsDraftProvider Function(SelectionProvider selection) draft,
  InstructionsProvider Function(
    SelectionProvider selection,
    InstructionsDraftProvider draft,
  )
  instructions,
  LastDeliveryPhotosProvider Function() photos,
  PhotoImageFactory photoImages,
});

/// Session state shared by Stops and Instructions (research R3). Created on
/// first use and kept for the life of the router.
class RouteSession {
  RouteSession(this._providers);

  final ProvidersFactory _providers;
  SelectionProvider? _selection;
  InstructionsDraftProvider? _draft;

  SelectionProvider get selection => _selection ??= _providers.selection();
  InstructionsDraftProvider get draft => _draft ??= _providers.draft(selection);
}

/// Central route table (Constitution V). Both screens live in a [ShellRoute]
/// that provides the shared [SelectionProvider] and
/// [InstructionsDraftProvider] (contracts/instructions-screen-ui.md).
GoRouter createAppRouter(ProvidersFactory providers, {RouteSession? session}) {
  final shared = session ?? RouteSession(providers);
  return GoRouter(
    initialLocation: AppRoutes.stopsPath,
    routes: [
      ShellRoute(
        builder: (context, state, child) => MultiProvider(
          providers: [
            ChangeNotifierProvider<SelectionProvider>.value(
              value: shared.selection,
            ),
            ChangeNotifierProvider<InstructionsDraftProvider>.value(
              value: shared.draft,
            ),
          ],
          child: child,
        ),
        routes: [
          GoRoute(
            name: AppRoutes.stops,
            path: AppRoutes.stopsPath,
            builder: (context, state) => ChangeNotifierProvider<StopsProvider>(
              create: (_) => providers.stops()..loadFirstPage(),
              child: const StopsScreen(),
            ),
          ),
          GoRoute(
            name: AppRoutes.instructions,
            path: AppRoutes.instructionsPath,
            redirect: (context, state) =>
                state.extra is InstructionsArgs &&
                    !shared.selection.selection.isEmpty
                ? null
                : AppRoutes.stopsPath,
            builder: (context, state) => MultiProvider(
              providers: [
                ChangeNotifierProvider<InstructionsProvider>(
                  create: (ctx) => providers.instructions(
                    ctx.read<SelectionProvider>(),
                    ctx.read<InstructionsDraftProvider>(),
                  ),
                ),
                ChangeNotifierProvider<LastDeliveryPhotosProvider>(
                  create: (_) => providers.photos(),
                ),
                Provider<PhotoImageFactory>.value(value: providers.photoImages),
              ],
              child: const InstructionsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}

/// [AppNavigator] backed by GoRouter. Instructions is pushed so going back
/// returns to the Stops screen with the selection intact.
class GoRouterAppNavigator implements AppNavigator {
  GoRouterAppNavigator(this._router, this._messenger);

  final GoRouter _router;
  final GlobalKey<ScaffoldMessengerState> _messenger;

  @override
  void goToInstructions(InstructionsArgs args) {
    _router.pushNamed(AppRoutes.instructions, extra: args);
  }

  @override
  void backToStops() {
    if (_router.canPop()) {
      _router.pop();
    } else {
      _router.goNamed(AppRoutes.stops);
    }
  }

  @override
  void showMessage(String message) {
    final messenger = _messenger.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(appSnackBar(message));
  }
}
