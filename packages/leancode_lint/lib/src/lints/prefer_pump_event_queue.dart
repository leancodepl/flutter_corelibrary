/*
 * AI-Provenance:
 *   model: unknown
 *   harness: Claude Code
 */

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:leancode_lint/src/future_delays.dart';
import 'package:leancode_lint/src/helpers.dart';
import 'package:leancode_lint/src/test_directories.dart';

/// Reports a zero-duration wait in a test, such as
/// `Future<void>.delayed(Duration.zero)` or `Future.pause()`.
///
/// Such a wait lets the event loop turn only once, so a test that waits for a
/// longer chain of asynchronous work passes or fails depending on how many
/// turns that work happens to take. `pumpEventQueue()` from `package:test` and
/// `package:flutter_test` turns it many times, and says what the test waits
/// for.
///
/// Only files in a package's test directories (`test`, `integration_test`,
/// `test_driver`, `testing`, `patrol_test`) are checked, since `pumpEventQueue`
/// is not available elsewhere.
class PreferPumpEventQueue() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'prefer_pump_event_queue',
    'A zero-duration wait lets the event loop turn only once.',
    correctionMessage: "Try using 'pumpEventQueue()' instead.",
    severity: .WARNING,
  );

  static final _enabledContexts = Expando<bool>();

  /// Whether this rule is enabled for the library that [context] belongs to.
  ///
  /// Every rule enabled for a library is registered with the same
  /// [RuleContext] before any code is visited, so the answer is only reliable
  /// while visiting, not in [registerNodeProcessors] of another rule.
  static bool isEnabledIn(RuleContext context) =>
      _enabledContexts[context] ?? false;

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    _enabledContexts[context] = true;

    final visitor = _Visitor(this, context);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addDotShorthandConstructorInvocation(this, visitor)
      ..addMethodInvocation(this, visitor)
      ..addDotShorthandInvocation(this, visitor);
  }
}

class _Visitor(final AnalysisRule rule, final RuleContext context)
    extends SimpleAstVisitor<void> {
  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      _checkDelay(node);

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => _checkDelay(node);

  @override
  void visitMethodInvocation(MethodInvocation node) =>
      _checkPause(node, node.methodName);

  @override
  void visitDotShorthandInvocation(DotShorthandInvocation node) =>
      _checkPause(node, node.memberName);

  void _checkDelay(Expression node) {
    final duration = durationOfPlainDelay(node);
    if (duration != null && isZeroDuration(duration)) {
      _report(node);
    }
  }

  void _checkPause(InvocationExpression node, SimpleIdentifier name) {
    if (name case SimpleIdentifier(
      name: 'pause',
      element: MethodElement(
        isStatic: true,
        enclosingElement: InterfaceElement(
          thisType: InterfaceType(isDartAsyncFuture: true),
        ),
      ),
    )) {
      final isZero = switch (node.argumentList.arguments) {
        [] => true,
        [final Expression duration] => isZeroDuration(duration),
        _ => false,
      };
      if (isZero) {
        _report(node);
      }
    }
  }

  void _report(Expression node) {
    if (context.isInAnyTestDirectory) {
      rule.reportAtNode(node);
    }
  }
}

const _pumpEventQueue = 'pumpEventQueue';

class ReplaceWithPumpEventQueue({required super.context})
    extends ResolvedCorrectionProducer {
  static const kind = FixKind(
    'leancode_lint.fix.replaceWithPumpEventQueue',
    DartFixKindPriority.standard,
    "Replace with 'pumpEventQueue()'",
  );

  @override
  FixKind get fixKind => kind;

  // Not automatic, because `pumpEventQueue()` waits longer: a test that checks
  // an intermediate state may start to fail.
  @override
  CorrectionApplicability get applicability => .acrossFiles;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final String? library;
    if (unitResult.libraryFragment.scope.lookup(_pumpEventQueue).getter !=
        null) {
      library = null;
    } else if (dependsOnPackage('flutter_test')) {
      library = 'package:flutter_test/flutter_test.dart';
    } else if (dependsOnPackage('test')) {
      library = 'package:test/test.dart';
    } else {
      return;
    }

    await builder.addDartFileEdit(file, (builder) {
      if (library != null) {
        builder.importLibraryElement(
          .parse(library),
          showName: _pumpEventQueue,
        );
      }
      builder.addSimpleReplacement(range.node(node), '$_pumpEventQueue()');
    });
  }
}
