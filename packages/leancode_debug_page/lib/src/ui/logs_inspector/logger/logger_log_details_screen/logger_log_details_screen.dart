import 'dart:async';

import 'package:leancode_debug_page/src/ui/debug_page_route.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/logger/level_color_extension.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/map_view.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/widgets/share_button.dart';
import 'package:leancode_debug_page/src/ui/status_color_extension.dart';
import 'package:leancode_debug_page/src/ui/typography.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

class LoggerLogDetailsRoute extends DebugPageRoute {
  LoggerLogDetailsRoute({required LogRecord logRecord})
    : super(builder: (context) => LoggerLogDetailsScreen(logRecord: logRecord));
}

class LoggerLogDetailsScreen extends StatelessWidget {
  const LoggerLogDetailsScreen({super.key, required this.logRecord});

  final LogRecord logRecord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final levelColor = logRecord.level.color(context);

    // Build the map with all available information
    final Map<Object, Object> logDetailsMap = {
      'Logger name': logRecord.loggerName,
      'Level': logRecord.level,
      'Time': logRecord.time,
      'Sequence number': logRecord.sequenceNumber,
    };

    // Add zone information if available
    if (logRecord.zone != Zone.root) {
      logDetailsMap['Zone'] = logRecord.zone.toString();
    }

    // Add error information if available
    if (logRecord.error != null) {
      logDetailsMap['Error'] = logRecord.error.toString();
    }

    // Build the widgets list
    final widgets = [
      MapView(map: logDetailsMap),
      const SizedBox(height: 16),
      if (logRecord.message.isNotEmpty) ...[
        Text(
          'Message:',
          style: DebugPageTypography.medium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(logRecord.message, style: DebugPageTypography.medium),
        const SizedBox(height: 16),
      ],
    ];

    // Add stack trace if available
    if (logRecord.stackTrace != null) {
      widgets.addAll([
        Text(
          'Stack trace:',
          style: DebugPageTypography.medium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Text(
              logRecord.stackTrace.toString(),
              style: DebugPageTypography.codeBlock,
            ),
          ),
        ),
      ]);
    }

    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: ShareButton(
        onPressed: (sharePositionOrigin) => SharePlus.instance.share(
          ShareParams(
            text: _shareLogDetails(),
            sharePositionOrigin: sharePositionOrigin,
          ),
        ),
      ),
      appBar: AppBar(
        title: const Text('Logger log details'),
        backgroundColor: levelColor,
        foregroundColor: levelColor.onStatusColor,
      ),
      body: ListView(padding: const EdgeInsets.all(24), children: widgets),
    );
  }

  String _shareLogDetails() {
    final buffer = StringBuffer()
      ..writeln('Logger: ${logRecord.loggerName}')
      ..writeln('Level: ${logRecord.level}')
      ..writeln('Time: ${logRecord.time}')
      ..writeln('Sequence: ${logRecord.sequenceNumber}');

    if (logRecord.zone != Zone.root) {
      buffer.writeln('Zone: ${logRecord.zone}');
    }

    if (logRecord.error != null) {
      buffer.writeln('Error: ${logRecord.error}');
    }

    if (logRecord.message.isNotEmpty) {
      buffer
        ..writeln('\nMessage:')
        ..writeln(logRecord.message);
    }

    if (logRecord.stackTrace != null) {
      buffer
        ..writeln('\nStack trace:')
        ..writeln(logRecord.stackTrace);
    }

    return buffer.toString();
  }
}
