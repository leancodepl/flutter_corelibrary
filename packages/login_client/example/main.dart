import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_client/login_client.dart';

Future<void> main() async {
  final loginClient = LoginClient(
    oAuthSettings: OAuthSettings(
      authorizationUri: Uri.parse('https://auth.example.com/token'),
      clientId: 'example_app',
    ),
    // Forgets the credentials when the app closes. In a Flutter app, use
    // `FlutterSecureCredentialsStorage` from package:login_client_flutter.
    credentialsStorage: InMemoryCredentialsStorage(),
    // Leave it out to use the real network.
    httpClient: MockClient(FakeBackend().handle),
    logger: (message) => stdout.writeln('  [LoginClient] $message'),
  );

  // Restores the credentials saved the last time.
  await loginClient.initialize();
  stdout.writeln('Logged in: ${loginClient.loggedIn}');

  try {
    await loginClient.logIn(
      const ResourceOwnerPasswordStrategy('user', 'wrong password'),
    );
  } on AuthorizationException catch (err) {
    stdout.writeln('Could not log in: ${err.error}');
  }

  await loginClient.logIn(
    const ResourceOwnerPasswordStrategy('user', 'password'),
  );
  stdout.writeln('Logged in: ${loginClient.loggedIn}');

  // `LoginClient` is an HTTP client that adds the access token to requests. The
  // backend rejects the first token, so it's refreshed on the way.
  final response = await loginClient.get(
    Uri.parse('https://api.example.com/flowers'),
  );
  stdout.writeln('Flowers: ${response.body}');

  await loginClient.logOut();
  stdout.writeln('Logged in: ${loginClient.loggedIn}');

  await loginClient.dispose();
}

/// Pretends to be the server, so that the example works without one.
class FakeBackend() {
  Future<http.Response> handle(http.Request request) async {
    if (request.url.host == 'api.example.com') {
      return request.headers['authorization'] == 'Bearer refreshed-token'
          ? http.Response('Rose, Tulip', 200)
          : http.Response('', 401);
    }

    return switch (request.bodyFields) {
      {'grant_type': 'password', 'password': 'password'} => _token(
        'expired-token',
      ),
      {'grant_type': 'refresh_token'} => _token('refreshed-token'),
      _ => _json({'error': 'invalid_grant'}, 400),
    };
  }

  http.Response _token(String accessToken) => _json({
    'access_token': accessToken,
    'refresh_token': 'refresh-token',
    'token_type': 'bearer',
  }, 200);

  http.Response _json(Map<String, String> body, int statusCode) =>
      http.Response(
        jsonEncode(body),
        statusCode,
        headers: {'content-type': 'application/json'},
      );
}
