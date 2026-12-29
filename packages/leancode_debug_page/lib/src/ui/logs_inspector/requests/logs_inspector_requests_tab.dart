import 'package:leancode_debug_page/leancode_debug_page.dart';
import 'package:leancode_debug_page/src/models/request_log_record.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/requests/request_log_tile.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/requests/requests_tab_filters_menu.dart';
import 'package:leancode_debug_page/src/ui/typography.dart';
import 'package:material_ui/material_ui.dart';

class const LogsInspectorRequestsTab({
  super.key,
  required final DebugPageController _controller,
  required final bool _showFilters,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_showFilters) RequestsTabFiltersMenu(controller: _controller),
        Expanded(
          child: _LogsInspectorRequestsTabContent(controller: _controller),
        ),
      ],
    );
  }
}

class const _LogsInspectorRequestsTabContent({
  required final DebugPageController _controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RequestLogRecord>>(
      initialData: _controller.requestsLogs,
      stream: _controller.requestsLogStream,
      builder: (context, snapshot) {
        final logs = snapshot.data;

        if (logs == null || logs.isEmpty) {
          return const _EmptyPlaceholder();
        }

        return ListView(
          children: ListTile.divideTiles(
            context: context,
            tiles: logs.reversed.map(
              (log) => RequestLogTile(
                log: log,
                ignoredBasePath: _controller.ignoredBasePath,
              ),
            ),
          ).toList(),
        );
      },
    );
  }
}

class const _EmptyPlaceholder() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text('No requests yet', style: DebugPageTypography.medium),
    );
  }
}
