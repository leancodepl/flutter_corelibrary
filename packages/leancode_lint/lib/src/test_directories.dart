/*
 * AI-Provenance:
 *   model: unknown
 *   harness: Claude Code
 */

import 'package:analyzer/analysis_rule/rule_context.dart';

extension TestDirectories on RuleContext {
  /// Whether the library is in one of its package's test directories: the ones
  /// that [isInTestDirectory] knows (`test`, `integration_test`, `test_driver`
  /// and `testing`), or `patrol_test`, the default directory of Patrol tests.
  ///
  /// A custom `test_directory` from Patrol's pubspec configuration is not
  /// recognized, unless it's inside one of these.
  bool get isInAnyTestDirectory => isInTestDirectory || _isInPatrolDirectory;

  bool get _isInPatrolDirectory {
    final root = package?.root;
    if (root == null) {
      return false;
    }
    final pathContext = root.provider.pathContext;
    return pathContext.isWithin(
      pathContext.join(root.path, 'patrol_test'),
      definingUnit.file.path,
    );
  }
}
