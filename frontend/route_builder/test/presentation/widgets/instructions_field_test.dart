import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:route_builder/core/constants/app_strings.dart';
import 'package:route_builder/core/theme/app_theme.dart';
import 'package:route_builder/presentation/widgets/instructions_field.dart';

void main() {
  const id = 'stp_1';

  Future<List<String>> pump(
    WidgetTester tester, {
    String initial = '',
    bool readOnly = false,
    bool notSent = false,
  }) async {
    final changes = <String>[];
    var text = initial;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => InstructionsField(
              stopId: id,
              text: text,
              readOnly: readOnly,
              notSent: notSent,
              onChanged: (v) {
                changes.add(v);
                setState(() => text = v);
              },
            ),
          ),
        ),
      ),
    );
    return changes;
  }

  String counter(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(InstructionsField.counterKey(id))).data!;

  String fieldText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(InstructionsField.fieldKey(id)))
      .controller!
      .text;

  testWidgets('empty field shows the placeholder and 0/200', (tester) async {
    await pump(tester);
    expect(find.text(AppStrings.instructionsPlaceholder), findsOneWidget);
    expect(counter(tester), '0/200');
  });

  testWidgets('typing updates the counter and reports every change', (
    tester,
  ) async {
    final changes = await pump(tester);
    await tester.enterText(find.byKey(InstructionsField.fieldKey(id)), 'Ring');
    await tester.pump();
    expect(changes.last, 'Ring');
    expect(counter(tester), '4/200');
  });

  testWidgets('input past 200 is cut, emoji are not split', (tester) async {
    await pump(tester);
    final field = find.byKey(InstructionsField.fieldKey(id));
    await tester.enterText(field, 'a' * 250);
    await tester.pump();
    expect(fieldText(tester).length, 200);
    expect(counter(tester), '200/200');

    // 199 + a 2-unit emoji would be 201: the emoji is dropped, not split.
    await tester.enterText(field, '${'a' * 199}😀');
    await tester.pump();
    expect(fieldText(tester), 'a' * 199);
  });

  testWidgets('read-only ignores input', (tester) async {
    final changes = await pump(tester, initial: 'Kept', readOnly: true);
    final f = tester.widget<TextField>(
      find.byKey(InstructionsField.fieldKey(id)),
    );
    expect(f.readOnly, isTrue);
    expect(changes, isEmpty);
  });

  testWidgets('"Not sent to the driver" note', (tester) async {
    await pump(tester, initial: 'x', notSent: true);
    expect(find.byKey(InstructionsField.notSentKey(id)), findsOneWidget);
    expect(find.text(AppStrings.notSentToDriver), findsOneWidget);
  });

  testWidgets('formatter keeps the old value when typing at the limit', (
    tester,
  ) async {
    const f = InstructionsLengthFormatter();
    final full = TextEditingValue(text: 'a' * 200);
    final next = TextEditingValue(text: '${'a' * 200}b');
    expect(f.formatEditUpdate(full, next), full);
    // Inserting in the middle of a full field is also ignored.
    final middle = TextEditingValue(text: '${'a' * 100}b${'a' * 100}');
    expect(f.formatEditUpdate(full, middle), full);
    // Replacing a full field with longer text keeps the first 200.
    final replaced = TextEditingValue(text: 'b' * 210);
    expect(f.formatEditUpdate(full, replaced).text, 'b' * 200);
  });
}
