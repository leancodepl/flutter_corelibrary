import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_client/login_client.dart';
import 'package:login_client_flutter/login_client_flutter.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final loginClient = createLoginClient();
  // Restores the credentials from the secure storage, so users stay logged in
  // after they restart the app.
  await loginClient.initialize();

  runApp(ExampleApp(loginClient: loginClient));
}

LoginClient createLoginClient() => LoginClient(
  oAuthSettings: OAuthSettings(
    authorizationUri: Uri.parse('https://auth.example.com/token'),
    clientId: 'example_app',
  ),
  credentialsStorage: const FlutterSecureCredentialsStorage(),
  // Pretends to be the server. Leave it out to use the real network.
  httpClient: MockClient(
    (request) async => http.Response(
      jsonEncode({'access_token': 'token', 'token_type': 'bearer'}),
      200,
      headers: {'content-type': 'application/json'},
    ),
  ),
);

class const ExampleApp({super.key, required final LoginClient loginClient})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: StreamBuilder(
            stream: loginClient.onCredentialsChanged,
            builder: (context, _) => loginClient.loggedIn
                ? FilledButton(
                    onPressed: loginClient.logOut,
                    child: const Text('Log out'),
                  )
                : FilledButton(
                    onPressed: () => loginClient.logIn(
                      const ResourceOwnerPasswordStrategy('user', 'password'),
                    ),
                    child: const Text('Log in'),
                  ),
          ),
        ),
      ),
    );
  }
}
