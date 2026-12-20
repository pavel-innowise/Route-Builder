import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/instructions_args.dart';
import '../../presentation/navigation/app_navigator.dart';
import '../../presentation/providers/selection_provider.dart';
import '../../presentation/providers/stops_provider.dart';
import '../../presentation/screens/instructions_placeholder_screen.dart';
import '../../presentation/screens/stops_screen.dart';

abstract final class AppRoutes {
  static const String stops = 'stops';
  static const String stopsPath = '/stops';
  static const String instructions = 'instructions';
  static const String instructionsPath = '/instructions';
}

typedef ProvidersFactory = ({
  StopsProvider Function() stops,
  SelectionProvider Function() selection,
});

/// Central route table (Constitution V).
GoRouter createAppRouter(ProvidersFactory providers) {
  return GoRouter(
    initialLocation: AppRoutes.stopsPath,
    routes: [
      GoRoute(
        name: AppRoutes.stops,
        path: AppRoutes.stopsPath,
        builder: (context, state) => MultiProvider(
          providers: [
            ChangeNotifierProvider<StopsProvider>(
              create: (_) => providers.stops()..loadFirstPage(),
            ),
            ChangeNotifierProvider<SelectionProvider>(
              create: (_) => providers.selection(),
            ),
          ],
          child: const StopsScreen(),
        ),
      ),
      GoRoute(
        name: AppRoutes.instructions,
        path: AppRoutes.instructionsPath,
        redirect: (context, state) =>
            state.extra is InstructionsArgs ? null : AppRoutes.stopsPath,
        builder: (context, state) => InstructionsPlaceholderScreen(
          args: state.extra! as InstructionsArgs,
        ),
      ),
    ],
  );
}

/// [AppNavigator] backed by GoRouter. Instructions is pushed so going back
/// returns to the Stops screen with the selection intact.
class GoRouterAppNavigator implements AppNavigator {
  GoRouterAppNavigator(this._router);

  final GoRouter _router;

  @override
  void goToInstructions(InstructionsArgs args) {
    _router.pushNamed(AppRoutes.instructions, extra: args);
  }
}
