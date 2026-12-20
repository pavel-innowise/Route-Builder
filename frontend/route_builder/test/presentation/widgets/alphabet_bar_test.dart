import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/theme/app_colors.dart';
import 'package:route_builder/presentation/screens/stops_screen.dart';
import 'package:route_builder/presentation/widgets/alphabet_bar.dart';
import 'package:route_builder/presentation/widgets/stop_row.dart';
import 'package:route_builder/presentation/widgets/stops_search_field.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

Color letterColor(WidgetTester tester, String letter) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(AlphabetBar.letterKey(letter)),
        matching: find.byType(Text),
      ),
    )
    .style!
    .color!;

double scrollOffset(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .pixels;

void main() {
  testWidgets('tapping Z jumps to Zen Nails / Zita Deli and highlights Z', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    expect(find.byKey(StopRow.rowKey('stp_1023')), findsNothing);
    final sw = Stopwatch()..start();
    await tester.tap(find.byKey(AlphabetBar.letterKey('Z')));
    await tester.pump();
    sw.stop();
    expect(find.byKey(StopRow.rowKey('stp_1023')), findsOneWidget);
    expect(find.byKey(StopRow.rowKey('stp_1006')), findsOneWidget);
    expect(letterColor(tester, 'Z'), AppColors.primary);
    expect(sw.elapsedMilliseconds, lessThan(500), reason: 'SC-009');
  });

  testWidgets('a letter with no stops is inactive and does nothing', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    expect(letterColor(tester, 'X'), AppColors.letterInactive);
    final before = scrollOffset(tester);
    await tester.tap(find.byKey(AlphabetBar.letterKey('X')));
    await tester.pump();
    expect(scrollOffset(tester), before);
  });

  testWidgets('manual scrolling updates the highlighted letter', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    expect(letterColor(tester, 'A'), AppColors.primary);
    await tester.drag(find.byKey(StopsScreen.listKey), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(letterColor(tester, 'A'), isNot(AppColors.primary));
    final highlighted = [
      for (final l in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''))
        if (letterColor(tester, l) == AppColors.primary) l,
    ];
    expect(highlighted, hasLength(1));
  });

  testWidgets('with no search results tapping does not scroll or throw', (
    tester,
  ) async {
    await pumpStopsScreen(tester, InMemoryStopsRepository(stagingStops));
    await tester.enterText(find.byKey(StopsSearchField.fieldKey), 'xyz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(letterColor(tester, 'A'), AppColors.letterInactive);
    await tester.tap(find.byKey(AlphabetBar.letterKey('A')));
    await tester.pump();
    expect(scrollOffset(tester), 0);
    expect(tester.takeException(), isNull);
  });
}
