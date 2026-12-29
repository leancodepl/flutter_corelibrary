import 'package:flutter_test/flutter_test.dart';
import 'package:override_api_endpoint_example/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('remembers the endpoint from the deep link until cleared', () async {
    SharedPreferences.setMockInitialValues({});

    Future<String> start([String? link]) async => (await getApiEndpoint(
      () async => link == null ? null : Uri.parse(link),
    )).toString();

    expect(await start(), 'https://api.example.com');
    expect(
      await start(
        'app://app/override?apiAddress=https%3A%2F%2Flocal.example.com',
      ),
      'https://local.example.com',
    );
    expect(await start(), 'https://local.example.com');
    expect(
      await start('app://app/override?apiAddress=clear'),
      'https://api.example.com',
    );
    expect(await start(), 'https://api.example.com');
  });
}
