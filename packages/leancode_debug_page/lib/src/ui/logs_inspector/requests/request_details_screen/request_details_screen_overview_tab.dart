import 'package:flutter/widgets.dart';
import 'package:leancode_debug_page/src/models/request_log_record.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/map_view.dart';

class const RequestDetailsScreenOverviewTab({
  super.key,
  required final RequestLogRecord requestLog,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MapView(
      map: {
        'Method': requestLog.method,
        'Host': requestLog.url.host,
        'Endpoint': requestLog.url.path,
        'Status code': requestLog.statusCode,
        'Start time': requestLog.startTime,
        'End time': requestLog.endTime,
        'Duration': requestLog.duration,
      },
    );
  }
}
