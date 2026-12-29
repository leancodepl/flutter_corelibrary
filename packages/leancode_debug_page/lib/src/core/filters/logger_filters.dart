import 'package:leancode_debug_page/src/models/filter.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/logger/logger_tab_filters_menu.dart';
import 'package:logging/logging.dart';

class const LoggerLevelFilter({required final Level desiredLevel})
    implements Filter<LogRecord> {
  @override
  Future<bool> filter(LogRecord logRecord) async {
    if (desiredLevel == Level.FINE) {
      return [Level.FINE, Level.FINER, Level.FINEST].contains(logRecord.level);
    }

    return logRecord.level == desiredLevel;
  }
}

class const LoggerSearchFilter({
  required final LogSearchType type,
  required final String phrase,
}) implements Filter<LogRecord> {
  @override
  Future<bool> filter(LogRecord logRecord) async {
    bool? loggerName;
    bool? message;

    final lowercasePhrase = phrase.toLowerCase();

    if ([LogSearchType.loggerName, LogSearchType.all].contains(type)) {
      loggerName = logRecord.loggerName.toLowerCase().contains(lowercasePhrase);
    }

    if ([LogSearchType.logMessage, LogSearchType.all].contains(type)) {
      message = logRecord.message.toLowerCase().contains(lowercasePhrase);
    }

    return switch (type) {
      LogSearchType.loggerName => loggerName ?? false,
      LogSearchType.logMessage => message ?? false,
      LogSearchType.all when (loggerName ?? false) || (message ?? false) =>
        true,
      _ => false,
    };
  }
}
