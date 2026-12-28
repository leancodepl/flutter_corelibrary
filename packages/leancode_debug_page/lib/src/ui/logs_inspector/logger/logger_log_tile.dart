import 'package:leancode_debug_page/src/models/log_record_format_extension.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/logger/level_color_extension.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/logger/logger_log_details_screen/logger_log_details_screen.dart';
import 'package:leancode_debug_page/src/ui/status_color_extension.dart';
import 'package:leancode_debug_page/src/ui/typography.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

class LoggerLogTile extends StatelessWidget {
  const LoggerLogTile({super.key, required this.log});

  final LogRecord log;

  @override
  Widget build(BuildContext context) {
    final color = log.level.color(context);

    return Material(
      color: color,
      child: ListTile(
        textColor: color.onStatusColor,
        iconColor: color.onStatusColor,
        onTap: () =>
            Navigator.of(context).push(LoggerLogDetailsRoute(logRecord: log)),
        title: Text(
          log.format(),
          style: DebugPageTypography.medium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
