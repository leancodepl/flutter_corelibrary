import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/src/helpers/arguments.dart';
import 'package:leancode_lint/src/helpers/expressions.dart';

/// Reports `onTapHint` and `onLongPressHint` passed to `Semantics`, and
/// `hintOverrides` passed to `SemanticsProperties`, without a `hint`.
///
/// Hint overrides only change the hint Android reads for an action ("double
/// tap to ..."). iOS always ignores them, so without a `hint` VoiceOver users
/// get no hint at all.
class HintOverridesRequireHint() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'hint_overrides_require_hint',
    "'{0}' is ignored on iOS, so VoiceOver users don't hear this hint.",
    correctionMessage: "Try also setting 'hint'.",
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
      _check(node, node.argumentList);

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => _check(node, node.argumentList);

  void _check(Expression node, ArgumentList arguments) {
    final hintOverrides = switch (node) {
      _ when isExpressionExactlyType(node, 'Semantics', 'flutter') => const [
        'onTapHint',
        'onLongPressHint',
      ],
      _ when isExpressionExactlyType(node, 'SemanticsProperties', 'flutter') =>
        const ['hintOverrides'],
      _ => const <String>[],
    };
    if (hintOverrides.isEmpty ||
        namedArgumentValue(arguments, 'hint') != null) {
      return;
    }

    for (final argument in arguments.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;
      if (hintOverrides.contains(name) &&
          argument.argumentExpression is! NullLiteral) {
        rule.reportAtToken(argument.name, arguments: [name]);
      }
    }
  }
}
