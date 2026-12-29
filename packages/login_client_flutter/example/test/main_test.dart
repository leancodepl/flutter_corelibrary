import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:login_client_flutter_example/main.dart';

void main() {
  testWidgets('stays logged in after a restart', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    Future<void> start() async {
      final loginClient = createLoginClient();
      await loginClient.initialize();
      await tester.pumpWidget(
        ExampleApp(key: UniqueKey(), loginClient: loginClient),
      );
    }

    await start();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Log out'), findsOneWidget);

    await start();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    await start();
    expect(find.text('Log in'), findsOneWidget);
  });
}
