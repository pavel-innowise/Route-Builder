import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(RouteBuilderApp(router: getIt<GoRouter>()));
}
