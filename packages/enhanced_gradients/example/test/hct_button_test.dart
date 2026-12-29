import 'package:enhanced_gradients/enhanced_gradients.dart';
import 'package:example/comparisons.dart';
import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('HctButton passes through the HCT midpoint', (tester) async {
    final ButtonExample(:colors) = buttonExamples.first;

    Future<void> pumpButton(Color color) => tester.pumpWidget(
      MaterialApp(
        home: HctButton(color: color, label: 'Start', onPressed: () {}),
      ),
    );
    Color? background() => tester
        .widget<Material>(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(Material),
          ),
        )
        .color;

    await pumpButton(colors.begin);
    expect(background(), colors.begin);

    await pumpButton(colors.end);
    await tester.pump(const Duration(milliseconds: 300));
    expect(background(), lerpHct(colors.begin, colors.end, 0.5));

    await tester.pumpAndSettle();
    expect(background(), lerpHct(colors.begin, colors.end, 1));
  });

  testWidgets('the example app toggles and shuffles', (tester) async {
    await tester.pumpWidget(const MainApp());

    await tester.tap(find.byType(HctButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Pause'), findsNWidgets(2));

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
