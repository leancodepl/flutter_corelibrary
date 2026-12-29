import 'package:flutter_test/flutter_test.dart';
import 'package:leancode_analytics_base_example/main.dart';

void main() {
  testWidgets('logs screens and events', (tester) async {
    final logs = <String>[];

    await tester.pumpWidget(ExampleApp(analytics: LogAnalytics(logs.add)));
    await tester.tap(find.text('Buy a flower'));

    expect(logs, [
      'screen home',
      'tap {key: buy, label: Buy a flower}',
      'purchase {amount: 1}',
    ]);
  });
}
