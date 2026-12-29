import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';
import 'package:override_api_endpoint/override_api_endpoint.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final apiEndpoint = await getApiEndpoint(AppLinks().getInitialLink);

  runApp(ExampleApp(apiEndpoint: apiEndpoint));
}

/// Opening the app with
/// `app://app/override?apiAddress=https%3A%2F%2Flocal.example.com` makes it use
/// `https://local.example.com`, also the next time it starts.
///
/// `app://app/override?apiAddress=clear` brings back the default endpoint.
Future<Uri> getApiEndpoint(Future<Uri?> Function() getInitialUri) async {
  return await overrideApiEndpoint(
    sharedPreferences: await SharedPreferences.getInstance(),
    getInitialUri: getInitialUri,
    deeplinkOverrideSegment: 'override',
    deeplinkQueryParameter: 'apiAddress',
    defaultEndpoint: Uri.parse('https://api.example.com'),
  );
}

class const ExampleApp({super.key, required final Uri apiEndpoint})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(body: Center(child: Text('API endpoint: $apiEndpoint'))),
    );
  }
}
