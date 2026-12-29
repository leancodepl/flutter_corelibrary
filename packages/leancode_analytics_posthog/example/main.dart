import 'package:flutter/widgets.dart';
import 'package:leancode_analytics_posthog/leancode_analytics_posthog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // On mobile, turn off the automatic setup in the native projects first. On
  // web, PostHog is set up in `index.html`. See the posthog_flutter README.
  await Posthog().setup(PostHogConfig('<your project token>'));

  runApp(ExampleApp(analytics: PostHogLeanAnalytics()));
}

class const ExampleApp({super.key, required final LeanAnalytics analytics})
    extends StatelessWidget {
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
class ExampleRoute({
  @override required final String id,
  required WidgetBuilder builder,
}) extends PageRouteBuilder<void> implements LeanAnalyticsRoute {
  this : super(pageBuilder: (context, _, _) => builder(context));

  @override
  Map<String, dynamic>? get analyticsParams => null;
}

class const HomePage({super.key, required final LeanAnalytics analytics})
    extends StatelessWidget {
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
