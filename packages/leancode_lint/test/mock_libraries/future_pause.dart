/*
 * AI-Provenance:
 *   model: unknown
 *   harness: Claude Code
 */

part of '../mock_libraries.dart';

/// Adds `Future.pause`, which the mock SDK of `analyzer_testing` lacks.
mixin MockFuturePause on AnalysisRuleTest {
  @override
  void setUp() {
    super.setUp();

    final file = getFile(join(sdkRoot.path, 'lib', 'async', 'async.dart'));
    const anchor = 'abstract interface class Future<T> {';
    final content = file.readAsStringSync();
    if (!content.contains(anchor)) {
      throw StateError('Could not find Future in the mock SDK.');
    }
    file.writeAsStringSync(
      content.replaceFirst(anchor, '''
$anchor
  @Since("3.13")
  static Future<void> pause([Duration duration = Duration.zero]) => throw 0;
'''),
    );
  }
}
