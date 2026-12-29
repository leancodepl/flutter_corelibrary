import 'package:flutter/widgets.dart';
import 'package:leancode_analytics_base/leancode_analytics_base.dart';

void main() => runApp(ExampleApp(analytics: LogAnalytics(debugPrint)));

/// An implementation of [LeanAnalytics] that only writes to a log.
///
/// A real one sends the events to an analytics service.
class LogAnalytics(final void Function(String message) log)
    implements LeanAnalytics {
  @override
  void register(AnalyticsEvent event) => log('${event.name} ${event.params}');

  @override
  List<NavigatorObserver> get navigatorObservers => [LogObserver(log)];
}

/// Logs a screen view for every [LeanAnalyticsRoute].
class LogObserver(final void Function(String message) log)
    extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route case LeanAnalyticsRoute(:final id)) {
      log('screen $id');
    }
  }
}

class const ExampleApp({super.key, required final LeanAnalytics analytics})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFFFFFFFF),
      navigatorObservers: analytics.navigatorObservers,
      onGenerateRoute: (settings) => ExampleRoute(
        id: 'home',
        builder: (context) => HomePage(analytics: analytics),
      ),
    );
  }
}

/// A route that is tracked as a screen under its [id].
class ExampleRoute({
  @override required final String id,
  required WidgetBuilder builder,
}) extends PageRouteBuilder<void> implements LeanAnalyticsRoute {
  this : super(pageBuilder: (context, _, _) => builder(context));

  @override
  Map<String, dynamic>? get analyticsParams => null;
}

/// An event with its own parameters.
class PurchaseAnalyticsEvent({required int amount}) extends AnalyticsEvent {
  this : super(name: 'purchase', params: {'amount': amount});
}

class const HomePage({super.key, required final LeanAnalytics analytics})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: () {
          analytics
            ..register(TapAnalyticsEvent(key: 'buy', label: 'Buy a flower'))
            ..register(PurchaseAnalyticsEvent(amount: 1));
        },
        child: const Text('Buy a flower'),
      ),
    );
  }
}
