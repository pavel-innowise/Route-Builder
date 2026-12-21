import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';

/// App-level messenger, so messages survive navigation (research R12).
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class RouteBuilderApp extends StatelessWidget {
  const RouteBuilderApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      scaffoldMessengerKey: appMessengerKey,
      routerConfig: router,
    );
  }
}
