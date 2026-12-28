import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:leancode_debug_page/src/models/log_gatherer.dart';
import 'package:leancode_debug_page/src/models/request_log_record.dart';
import 'package:rxdart/rxdart.dart';

/// An HTTP client that records the requests it sends and their responses, so that
/// the debug page can show them.
///
/// Requests are sent with `client`, or with a new [http.Client] if it is omitted.
class LoggingHttpClient({http.Client? client})
    extends http.BaseClient
    implements LogGatherer<RequestLogRecord> {
  this : _logsController = BehaviorSubject.seeded([]);

  final http.Client _httpClient = client ?? http.Client();
  final BehaviorSubject<List<RequestLogRecord>> _logsController;

  @override
  Stream<List<RequestLogRecord>> get logStream => _logsController.stream;
  @override
  List<RequestLogRecord> get logs => _logsController.value;

  /// Removes all recorded requests.
  void clear() {
    _logsController.add([]);
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final startTime = DateTime.now();
    final response = await _httpClient.send(request);
    final endTime = DateTime.now();

    final requestBody = _decodeRequestBodyForLogging(request);

    final responseBodyBytes = <int>[];
    final responseBodyCompleter = Completer<String>();

    _logsController.add(
      logs..add(
        RequestLogRecord(
          method: request.method,
          url: request.url,
          startTime: startTime,
          endTime: endTime,
          statusCode: response.statusCode,
          requestHeaders: request.headers,
          requestBody: requestBody,
          responseBodyCompleter: responseBodyCompleter,
          responseHeaders: response.headers,
        ),
      ),
    );

    return http.StreamedResponse(
      response.stream.doOnData(responseBodyBytes.addAll).doOnDone(() {
        responseBodyCompleter.complete(
          _decodeResponseBodyForLogging(responseBodyBytes, response),
        );
      }),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }
}

String? _decodeRequestBodyForLogging(http.BaseRequest request) {
  if (request is! http.Request) {
    return null;
  }

  try {
    return request.encoding.decode(request.bodyBytes);
  } on FormatException {
    return '[binary body, ${request.bodyBytes.length} bytes]';
  }
}

/// Guards [http.Response.body], which throws on bytes its charset can't decode.
String _decodeResponseBodyForLogging(
  List<int> bodyBytes,
  http.StreamedResponse response,
) {
  try {
    return http.Response.bytes(
      bodyBytes,
      response.statusCode,
      headers: response.headers,
    ).body;
  } on FormatException {
    return '[binary body, ${bodyBytes.length} bytes]';
  }
}
