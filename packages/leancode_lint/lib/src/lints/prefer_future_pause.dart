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
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:leancode_lint/src/future_delays.dart';
import 'package:leancode_lint/src/lints/prefer_pump_event_queue.dart';
import 'package:leancode_lint/src/test_directories.dart';

/// Reports `Future.delayed(duration)` without a computation, which
/// `Future.pause(duration)` says more clearly.
///
/// `Future.pause` was added in Dart 3.13, so libraries with a lower language
/// version are not checked.
///
/// A zero-duration delay in a package's test directories is not reported when
/// `prefer_pump_event_queue` is enabled, since that rule reports it instead.
class PreferFuturePause() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'prefer_future_pause',
    "'Future.delayed' without a computation only waits.",
    correctionMessage: "Try using 'Future.pause' instead.",
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this, context);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addDotShorthandConstructorInvocation(this, visitor);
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

  void _check(Expression node) {
    final duration = durationOfPlainDelay(node);
    if (duration == null || !_isFuturePauseAvailable) {
      return;
    }
    if (context.isInAnyTestDirectory &&
        isZeroDuration(duration) &&
        PreferPumpEventQueue.isEnabledIn(context)) {
      return;
    }
    rule.reportAtNode(node);
  }

  bool get _isFuturePauseAvailable {
    final version = context.libraryElement?.languageVersion.effective;
    return version != null &&
        (version.major > 3 || (version.major == 3 && version.minor >= 13));
  }
}

class ReplaceWithFuturePause({required super.context})
    extends ResolvedCorrectionProducer {
  static const kind = FixKind(
    'leancode_lint.fix.replaceWithFuturePause',
    DartFixKindPriority.standard,
    "Replace with 'Future.pause'",
  );

  @override
  FixKind get fixKind => kind;

  @override
  CorrectionApplicability get applicability => .automatically;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final call = node;
    if (call is! Expression) {
      return;
    }
    final duration = durationOfPlainDelay(call);
    if (duration == null) {
      return;
    }

    final (nameRange, name, arguments) = switch (call) {
      InstanceCreationExpression(
        constructorName: ConstructorName(:final type) && final constructorName,
        :final argumentList,
      ) =>
        (
          // Starts at the call, to also replace the `new` keyword.
          range.startEnd(call, constructorName),
          '${type.importPrefix?.toSource() ?? ''}${type.name.lexeme}.pause',
          argumentList,
        ),
      DotShorthandConstructorInvocation(
        :final constructorName,
        :final argumentList,
      ) =>
        (range.node(constructorName), 'pause', argumentList),
      _ => throw StateError('Unexpected delay: ${call.runtimeType}'),
    };

    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(nameRange, name);
      if (isZeroDuration(duration)) {
        // Zero is the default duration of `Future.pause`.
        builder.addDeletion(
          range.endStart(arguments.leftParenthesis, arguments.rightParenthesis),
        );
      } else if (arguments.arguments.last != duration) {
        builder.addDeletion(range.endEnd(duration, arguments.arguments.last));
      }
    });
  }
}
