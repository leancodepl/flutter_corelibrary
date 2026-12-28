import 'package:leancode_debug_page/src/models/filter.dart';
import 'package:leancode_debug_page/src/models/request_log_record.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/requests/requests_tab_filters_menu.dart';

class const RequestStatusFilter({required final RequestStatus desiredStatus})
    implements Filter<RequestLogRecord> {
  @override
  Future<bool> filter(RequestLogRecord requestLogRecord) async =>
      requestLogRecord.status == desiredStatus;
}

class const RequestSearchFilter({
  required final RequestSearchType type,
  required final String phrase,
}) implements Filter<RequestLogRecord> {
  @override
  Future<bool> filter(RequestLogRecord requestLogRecord) async {
    bool? url;
    bool? body;

    final lowercasePhrase = phrase.toLowerCase();

    if ([RequestSearchType.url, RequestSearchType.all].contains(type)) {
      url = requestLogRecord.url.toString().toLowerCase().contains(
        lowercasePhrase,
      );
    }

    if ([RequestSearchType.body, RequestSearchType.all].contains(type)) {
      if (requestLogRecord.responseBodyCompleter.isCompleted) {
        body = (await requestLogRecord.responseBodyCompleter.future)
            .toLowerCase()
            .contains(lowercasePhrase);
      }
    }

    return switch (type) {
      RequestSearchType.url => url ?? false,
      RequestSearchType.body => body ?? false,
      RequestSearchType.all when (url ?? true) || (body ?? true) => true,
      _ => false,
    };
  }
}
