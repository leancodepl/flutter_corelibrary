import 'package:leancode_debug_page/leancode_debug_page.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/logger/logger_log_tile.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/logger/logger_tab_filters_menu.dart';
import 'package:leancode_debug_page/src/ui/typography.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

class const LogsInspectorLoggerTab({
  super.key,
  required final DebugPageController _controller,
  required final bool _showFilters,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_showFilters) LoggerTabFiltersMenu(controller: _controller),
        Expanded(
          child: _LogsInspectorLoggerTabContent(controller: _controller),
        ),
      ],
    );
  }
}

class const _LogsInspectorLoggerTabContent({
  required final DebugPageController _controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<LogRecord>>(
      initialData: _controller.loggerLogs,
      stream: _controller.loggerLogStream,
      builder: (context, snapshot) {
        final logs = snapshot.data;

        if (logs == null || logs.isEmpty) {
          return const _EmptyPlaceholder();
        }

        return ListView(
          children: ListTile.divideTiles(
            context: context,
            tiles: logs.reversed.map((log) => LoggerLogTile(log: log)),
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
      child: Text('No logs yet', style: DebugPageTypography.medium),
    );
  }
}
