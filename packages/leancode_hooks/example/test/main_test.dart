import 'package:flutter_test/flutter_test.dart';
import 'package:leancode_hooks_example/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('focuses the field and searches after a delay', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FlowersPage()));
    await tester.pump();
    expect(find.text('Type a name'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(5));

    await tester.enterText(find.byType(TextField), 'lil');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ListTile), findsNWidgets(5));

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Lily'), findsOneWidget);
  });
}
