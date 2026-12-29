import 'package:flutter/widgets.dart';
import 'package:leancode_analytics_firebase/leancode_analytics_firebase.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Uses the Firebase config files of the native projects. With FlutterFire CLI,
  // pass `options: DefaultFirebaseOptions.currentPlatform`.
  await Firebase.initializeApp();

  runApp(ExampleApp(analytics: FirebaseLeanAnalytics()));
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.analytics});

  final LeanAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFFFFFFFF),
      // Logs a screen view for every `LeanAnalyticsRoute`.
      navigatorObservers: analytics.navigatorObservers,
      onGenerateRoute: (settings) => ExampleRoute(
        id: 'home',
        builder: (context) => HomePage(analytics: analytics),
      ),
    );
  }
}

/// A route that is logged as a screen view under its [id].
class ExampleRoute extends PageRouteBuilder<void>
    implements LeanAnalyticsRoute {
  ExampleRoute({required this.id, required WidgetBuilder builder})
      : super(pageBuilder: (context, _, __) => builder(context));

  @override
  final String id;

  @override
  Map<String, dynamic>? get analyticsParams => null;
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.analytics});

  final LeanAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: () {
          analytics.register(
            TapAnalyticsEvent(key: 'open_details', label: 'Open details'),
          );
          Navigator.of(context).push(
            ExampleRoute(
              id: 'details',
              builder: (context) => const Center(child: Text('Details')),
            ),
          );
        },
        child: const Text('Open details'),
      ),
    );
  }
}
