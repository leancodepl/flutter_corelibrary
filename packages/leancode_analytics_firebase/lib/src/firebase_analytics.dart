import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';
import 'package:leancode_analytics_base/leancode_analytics_base.dart';

import 'package:leancode_analytics_firebase/src/firebase_analytics_observer.dart';

/// Firebase Analytics implementation of [LeanAnalytics].
///
/// Uses Firebase Analytics to track events and screen views.
/// Requires Firebase to be initialized before use.
class FirebaseLeanAnalytics() implements LeanAnalytics {
  /// Creates an analytics client backed by the default Firebase app.
  this;

  /// Instance of [FirebaseAnalytics]
  static final FirebaseAnalytics _instance = FirebaseAnalytics.instance;

  @override
  Future<void> register(AnalyticsEvent event) async {
    await _instance.logEvent(name: event.name, parameters: event.params);
  }

  @override
  List<NavigatorObserver> get navigatorObservers => [
    FirebaseAnalyticsNavigationObserver(),
  ];
}
