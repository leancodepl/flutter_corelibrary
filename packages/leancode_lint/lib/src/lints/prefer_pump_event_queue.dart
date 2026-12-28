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
import 'package:leancode_lint/src/helpers/package_dependencies.dart';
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
/// Only waits directly inside the callbacks of `test`, `testWidgets`, `setUp`
/// and similar functions are reported. Elsewhere in a test file, for example in
/// a fake, the wait may simulate asynchronous work instead, and waiting longer
/// there can break the tests that use it.
///
/// Only files in a package's test directories (`test`, `integration_test`,
/// `test_driver`, `testing`, `patrol_test`) are checked.
class PreferPumpEventQueue() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'prefer_pump_event_queue',
    'A zero-duration wait lets the event loop turn only once.',
    correctionMessage: "Try using 'pumpEventQueue()' instead.",
    severity: .WARNING,
  );

  static final _enabledContexts = Expando<bool>();

  /// Whether this rule is enabled for the library that [context] belongs to and
  /// reports [node].
  ///
  /// Every rule enabled for a library is registered with the same
  /// [RuleContext] before any code is visited, so the answer is only reliable
  /// while visiting, not in [registerNodeProcessors] of another rule.
  static bool reports(Expression node, RuleContext context) =>
      (_enabledContexts[context] ?? false) &&
      context.isInAnyTestDirectory &&
      _isZeroDurationWait(node) &&
      _isDirectlyInTestCallback(node);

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
      _check(node);

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => _check(node);

  @override
  void visitMethodInvocation(MethodInvocation node) => _check(node);

  @override
  void visitDotShorthandInvocation(DotShorthandInvocation node) => _check(node);

  void _check(Expression node) {
    if (PreferPumpEventQueue.reports(node, context)) {
      rule.reportAtNode(node);
    }
  }
}

bool _isZeroDurationWait(Expression node) => switch (node) {
  MethodInvocation(:final methodName, :final argumentList) => _isZeroPause(
    methodName,
    argumentList,
  ),
  DotShorthandInvocation(:final memberName, :final argumentList) =>
    _isZeroPause(memberName, argumentList),
  _ => switch (durationOfPlainDelay(node)) {
    final duration? => isZeroDuration(duration),
    null => false,
  },
};

bool _isZeroPause(SimpleIdentifier name, ArgumentList arguments) =>
    switch (name) {
      SimpleIdentifier(
        name: 'pause',
        element: MethodElement(
          isStatic: true,
          enclosingElement: InterfaceElement(
            thisType: InterfaceType(isDartAsyncFuture: true),
          ),
        ),
      ) =>
        switch (arguments.arguments) {
          [] => true,
          [final Expression duration] => isZeroDuration(duration),
          _ => false,
        },
      _ => false,
    };

/// Functions that run the callbacks passed to them as a part of a test.
const _testFunctions = {
  // package:test and package:flutter_test
  'test',
  'testWidgets',
  'setUp',
  'setUpAll',
  'tearDown',
  'tearDownAll',
  'addTearDown',
  // package:patrol and package:patrol_finders
  'patrolTest',
  'patrolWidgetTest',
  'patrolSetUp',
  'patrolTearDown',
  // package:bloc_test
  'blocTest',
};

/// Whether the innermost function around [node] is a callback passed to one of
/// [_testFunctions], or to `WidgetTester.runAsync`.
///
/// Any other function in a test file, such as a method of a fake or a stubbed
/// answer, may use the wait to simulate asynchronous work.
bool _isDirectlyInTestCallback(AstNode node) {
  final function = node.thisOrAncestorOfType<FunctionBody>()?.parent;
  if (function is! FunctionExpression) {
    return false;
  }
  final call = switch (function.parent) {
    ArgumentList(:final parent) ||
    NamedArgument(parent: ArgumentList(:final parent)) => parent,
    _ => null,
  };
  return switch (call) {
    MethodInvocation(
      methodName: SimpleIdentifier(
        :final name,
        element: TopLevelFunctionElement(),
      ),
    ) =>
      _testFunctions.contains(name),
    MethodInvocation(
      methodName: SimpleIdentifier(name: 'runAsync', element: MethodElement()),
    ) =>
      true,
    _ => false,
  };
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
    if (_existingReference case final reference?) {
      await builder.addDartFileEdit(
        file,
        (builder) =>
            builder.addSimpleReplacement(range.node(node), '$reference()'),
      );
      return;
    }

    final String library;
    if (dependsOnPackage('flutter_test')) {
      library = 'package:flutter_test/flutter_test.dart';
    } else if (dependsOnPackage('test')) {
      library = 'package:test/test.dart';
    } else {
      return;
    }

    await builder.addDartFileEdit(file, (builder) {
      builder
        ..importLibraryElement(.parse(library), showName: _pumpEventQueue)
        ..addSimpleReplacement(range.node(node), '$_pumpEventQueue()');
    });
  }

  /// How the file can already refer to `pumpEventQueue`, including the import
  /// prefix if it needs one.
  String? get _existingReference {
    final fragment = unitResult.libraryFragment;
    if (fragment.scope.lookup(_pumpEventQueue).getter != null) {
      return _pumpEventQueue;
    }
    for (final prefix in fragment.prefixes) {
      if (prefix.scope.lookup(_pumpEventQueue).getter != null) {
        return '${prefix.name}.$_pumpEventQueue';
      }
    }
    return null;
  }
}
