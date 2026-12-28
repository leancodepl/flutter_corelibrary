import 'package:analysis_server_plugin/edit/fix/dart_fix_context.dart';
import 'package:analysis_server_plugin/edit/fix/fix.dart';
import 'package:analysis_server_plugin/src/correction/dart_change_workspace.dart';
import 'package:analysis_server_plugin/src/correction/fix_processor.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/src/test_instrumentation_service.dart';
import 'package:test/test.dart';

import 'assert_ranges.dart';

extension AssertFixesX on AnalysisRuleTest {
  // TODO: replace with a first-party solution
  // See https://github.com/dart-lang/sdk/issues/61889
  /// Asserts the diagnostics marked in [content], like
  /// [assertDiagnosticsInRanges], and that applying the fix of kind [fixKind]
  /// for each diagnostic with [code] results in [fixed].
  Future<void> assertFixes(
    String content, {
    required DiagnosticCode code,
    required FixKind fixKind,
    required String fixed,
  }) async {
    await assertDiagnosticsInRanges(content);
    expect(await applyFixes(code: code, fixKind: fixKind), fixed);
  }

  /// Returns the last resolved code with the fix of kind [fixKind] applied
  /// for each diagnostic with [code].
  Future<String> applyFixes({
    required DiagnosticCode code,
    required FixKind fixKind,
  }) async {
    final edits =
        <SourceEdit>[
            for (final fixes in await _computeFixes(code))
              ...fixes
                  .singleWhere((fix) => fix.kind == fixKind)
                  .change
                  .getFileEdit(testFile.path)!
                  .edits,
          ]
          // Apply later edits first so that earlier offsets stay valid.
          ..sort((a, b) => b.offset.compareTo(a.offset));
    return SourceEdit.applySequence(result.content, edits);
  }

  /// Returns the messages of the fixes offered for each diagnostic with [code]
  /// in the last resolved code.
  Future<List<List<String>>> fixMessages(DiagnosticCode code) async => [
    for (final fixes in await _computeFixes(code))
      [for (final fix in fixes) fix.change.message],
  ];

  Future<List<List<Fix>>> _computeFixes(DiagnosticCode code) async {
    final library = await result.session.getResolvedLibrary(
      testFile.path,
    ) as ResolvedLibraryResult;
    return [
      for (final diagnostic in result.diagnostics)
        if (diagnostic.diagnosticCode == code)
          await computeFixes(
            DartFixContext(
              instrumentationService: TestInstrumentationService(),
              workspace: DartChangeWorkspace([await session]),
              libraryResult: library,
              unitResult: result,
              error: diagnostic,
            ),
          ),
    ];
  }
}
