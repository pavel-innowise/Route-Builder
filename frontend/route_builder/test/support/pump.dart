import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:route_builder/core/theme/app_theme.dart';
import 'package:route_builder/domain/repositories/stops_repository.dart';
import 'package:route_builder/domain/usecases/get_stops_page.dart';
import 'package:route_builder/presentation/providers/selection_provider.dart';
import 'package:route_builder/presentation/providers/stops_provider.dart';
import 'package:route_builder/presentation/screens/stops_screen.dart';

import 'fakes.dart';

class StopsHarness {
  StopsHarness(this.stops, this.selection, this.navigator);
  final StopsProvider stops;
  final SelectionProvider selection;
  final RecordingNavigator navigator;
}

/// Pumps the Stops screen on a 390×844 phone (the design frame).
Future<StopsHarness> pumpStopsScreen(
  WidgetTester tester,
  StopsRepository repository, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
  EdgeInsets padding = const EdgeInsets.only(top: 47, bottom: 34),
  FakeClock? clock,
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

  final navigator = RecordingNavigator();
  final stops = StopsProvider(
    GetStopsPage(repository),
    clock: clock ?? FakeClock(DateTime(2026, 12, 20, 12)),
  );
  final selection = SelectionProvider(navigator);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider<StopsProvider>.value(value: stops),
          ChangeNotifierProvider<SelectionProvider>.value(value: selection),
        ],
        child: const StopsScreen(),
      ),
    ),
  );
  stops.loadFirstPage();
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return StopsHarness(stops, selection, navigator);
}

/// Text content of a widget found by [key] (plain or rich text).
String textOf(WidgetTester tester, Key key) {
  final widget = tester.widget(find.byKey(key));
  if (widget is Text) return widget.data ?? widget.textSpan!.toPlainText();
  throw StateError('not a Text: $widget');
}
