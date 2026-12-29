import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:leancode_lint/src/helpers/arguments.dart';
import 'package:leancode_lint/src/helpers/expressions.dart';
import 'package:leancode_lint/src/utils.dart';

class UsePadding() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'use_padding',
    'Use Padding widget instead of the Container widget with only the margin parameter.',
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addInstanceCreationExpression(this, _Visitor(this, context));
  }
}

class _Visitor(final AnalysisRule rule, final RuleContext context)
    extends SimpleAstVisitor<void> {
  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (isExpressionExactlyType(node, 'Container', 'flutter') &&
        isInstanceCreationExpressionOnlyUsingParameter(
          node,
          parameter: 'margin',
          // Ignores key and child parameters because both Container and Padding have them
          ignoredParameters: const {'key', 'child'},
        )) {
      rule.reportAtNode(node.constructorName);
    }
  }
}

Token? _findMarginParameterLabel(InstanceCreationExpression node) => node
    .argumentList
    .arguments
    .whereType<NamedArgument>()
    .firstWhereOrNull((e) => e.name.lexeme == 'margin')
    ?.name;

class UsePaddingFix({required super.context})
    extends ResolvedCorrectionProducer {
  @override
  FixKind get fixKind => const .new(
    'leancode_lint.fix.usePadding',
    DartFixKindPriority.standard,
    'Replace with Padding',
  );

  @override
  CorrectionApplicability get applicability => .automatically;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final expr = node.thisOrAncestorOfType<InstanceCreationExpression>()!;
    final margin = _findMarginParameterLabel(expr)!;
    await builder.addDartFileEdit(file, (builder) {
      builder
        ..addSimpleReplacement(range.diagnostic(diagnostic!), 'Padding')
        ..addSimpleReplacement(range.token(margin), 'padding');
    });
  }
}
