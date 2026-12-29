import 'package:flutter/widgets.dart';

import 'package:leancode_analytics_base/src/event.dart';

/// Base interface for analytics implementations.
///
/// Provides a unified API for tracking analytics events and observing
/// navigation changes across different analytics providers.
abstract interface class LeanAnalytics() {
  /// Creates a [LeanAnalytics].
  this;

  /// Registers an analytics event to be tracked.
  void register(AnalyticsEvent event);

  /// Returns a list of [NavigatorObserver]s for automatic screen tracking.
  List<NavigatorObserver> get navigatorObservers;
}
