import 'dart:async';

import 'package:leancode_debug_page/src/ui/logs_inspector/requests/request_details_screen/show_share_request_log_dialog.dart';

enum RequestStatus() {
  success,
  redirect,
  clientError,
  serverError,
  unknown,
}

class const RequestLogRecord({
  required final String method,
  required final Uri url,
  required final DateTime startTime,
  required final DateTime endTime,
  required final int statusCode,
  required final Map<String, String> requestHeaders,
  required final String? requestBody,
  required final Map<String, String> responseHeaders,
  required final Completer<String> responseBodyCompleter,
}) {
  Duration get duration => endTime.difference(startTime);

  bool get isResponseJson =>
      responseHeaders['content-type']?.contains('application/json') ?? false;

  RequestStatus get status {
    return switch (statusCode) {
      (final code) when 200 <= code && code < 300 => RequestStatus.success,
      (final code) when 300 <= code && code < 400 => RequestStatus.redirect,
      (final code) when 400 <= code && code < 500 => RequestStatus.clientError,
      (final code) when 500 <= code && code < 600 => RequestStatus.serverError,
      _ => RequestStatus.unknown,
    };
  }

  Future<String> toSummary(RequestSharingConfiguration configuration) async {
    final buffer = StringBuffer()
      ..writeln('HTTP Request')
      ..writeln('Method: $method')
      ..writeln('Url: $url')
      ..writeln('Status code: $statusCode')
      ..writeln('Start time: $startTime')
      ..writeln('End time: $endTime')
      ..writeln()
      ..writeln('Request headers: $requestHeaders')
      ..writeln('Request body: $requestBody')
      ..writeln()
      ..writeln('Response headers: $responseHeaders');

    if (configuration.includeResponse) {
      final responseBody = await responseBodyCompleter.future;
      buffer.writeln('Response body: $responseBody');
    }

    return buffer.toString();
  }
}
