import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:leancode_debug_page/src/core/logger_listener.dart';
import 'package:leancode_debug_page/src/core/logging_http_client.dart';
import 'package:leancode_debug_page/src/core/shake_detector.dart';
import 'package:leancode_debug_page/src/models/filter.dart';
import 'package:leancode_debug_page/src/models/request_log_record.dart';
import 'package:leancode_debug_page/src/ui/debug_page_route.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/logs_inspector.dart';
import 'package:logging/logging.dart';
import 'package:rxdart/rxdart.dart';

/// Collects HTTP requests and [Logger] logs, and opens and closes the debug page
/// that shows them.
///
/// Pass [navigatorObserver] to the app widget and the controller to a
/// `DebugPageOverlay`. Call [dispose] when the controller is no longer needed.
class DebugPageController({
  /// Whether to show a draggable button that opens the debug page.
  final bool showEntryButton = false,

  /// Whether shaking the device opens the debug page.
  final bool showOnShake = true,

  /// The base path to leave out of the URLs on the requests list.
  final String? ignoredBasePath,

  /// The client whose requests are shown on the debug page.
  required final LoggingHttpClient loggingHttpClient,

  /// The key of the navigator that the debug page is pushed to.
  required final GlobalKey<NavigatorState> navigatorKey,
}) {
  this : loggerListener = LoggerListener() {
    requestsFilters = ValueNotifier([]);
    _sourceRequestsStreamSubscription = loggingHttpClient.logStream.listen(
      _updateRequestsStream,
    );
    requestsFilters.addListener(
      () => _updateRequestsStream(loggingHttpClient.logs),
    );

    loggerFilters = ValueNotifier([]);
    _sourceLoggerLogsStreamSubscription = loggerListener.logStream.listen(
      _updateLoggerLogsStream,
    );
    loggerFilters.addListener(
      () => _updateLoggerLogsStream(loggerListener.logs),
    );

    if (showOnShake) {
      _shakeDetector = ShakeDetector.autoStart(
        shakeThresholdGravity: 4,
        onPhoneShake: open,
      );
    }
  }

  /// Tracks whether the debug page is open. It must be passed to the app widget's
  /// `navigatorObservers`.
  late final NavigatorObserver navigatorObserver = _Observer(_isOpen);

  final _isOpen = ValueNotifier(false);

  /// Whether the debug page is currently open.
  ValueListenable<bool> get isOpen => _isOpen;

  final LoggerListener loggerListener;
  ShakeDetector? _shakeDetector;

  late ValueNotifier<List<Filter<RequestLogRecord>>> requestsFilters;
  late ValueNotifier<List<Filter<LogRecord>>> loggerFilters;

  late StreamSubscription<List<RequestLogRecord>>
  _sourceRequestsStreamSubscription;
  final _requestsLogController = BehaviorSubject<List<RequestLogRecord>>();
  List<RequestLogRecord> get requestsLogs => _requestsLogController.value;
  Stream<List<RequestLogRecord>> get requestsLogStream =>
      _requestsLogController.stream;

  Future<void> _updateRequestsStream(List<RequestLogRecord> source) async {
    final filtered = await requestsFilters.value.apply(source);
    _requestsLogController.add(filtered);
  }

  late StreamSubscription<List<LogRecord>> _sourceLoggerLogsStreamSubscription;
  final _loggerLogController = BehaviorSubject<List<LogRecord>>();
  List<LogRecord> get loggerLogs => _loggerLogController.value;
  Stream<List<LogRecord>> get loggerLogStream => _loggerLogController.stream;

  Future<void> _updateLoggerLogsStream(List<LogRecord> source) async {
    final filtered = await loggerFilters.value.apply(source);
    _loggerLogController.add(filtered);
  }

  /// Opens the debug page. Does nothing if it is already open.
  void open() {
    if (_isOpen.value) {
      return;
    }

    navigatorKey.currentState!.push(LogsInspectorRoute(this));
  }

  /// Closes the debug page along with any of its details screens.
  void close() =>
      navigatorKey.currentState!.popUntil((route) => route is! DebugPageRoute);

  /// Removes all collected requests.
  void clearRequestsLogs() {
    loggingHttpClient.clear();
  }

  /// Removes all collected [Logger] logs.
  void clearLoggerLogs() {
    loggerListener.clear();
  }

  /// Stops collecting [Logger] logs and listening for shakes.
  ///
  /// [loggingHttpClient] is not closed.
  void dispose() {
    loggerListener.dispose();

    _shakeDetector?.stopListening();

    _sourceRequestsStreamSubscription.cancel();
    requestsFilters.dispose();

    _sourceLoggerLogsStreamSubscription.cancel();
    loggerFilters.dispose();
  }
}

class _Observer(final ValueNotifier<bool> notifier) extends NavigatorObserver {
  final _debugPageRoutes = <DebugPageRoute>[];

  void _updateNotifier() {
    notifier.value = _debugPageRoutes.isNotEmpty;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is DebugPageRoute) {
      _debugPageRoutes.add(route);
      _updateNotifier();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is DebugPageRoute) {
      _debugPageRoutes.remove(route);
      _updateNotifier();
    }
  }
}
