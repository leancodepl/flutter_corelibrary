import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/src/helpers.dart';

/// Reports a string literal with hardcoded text that is passed as text for
/// screen readers, for example `Icon(Icons.close, semanticLabel: 'Close')`.
/// A screen reader reads it out exactly as written, in a single language, so
/// it should come from the app's localizations instead.
///
/// The rule checks:
///
/// - `semanticsLabel` and `semanticLabel` arguments of any widget or function,
///   which covers `Text`, `Icon`, `Image` and design system widgets
/// - the text arguments of `Semantics`, `SemanticsProperties`,
///   `SemanticsHintOverrides` and `CustomSemanticsAction`, such as `label`,
///   `hint` and `value`
///
/// A literal is reported when its own text contains anything other than
/// whitespace, so `'${l10n.price}: $amount'` and `'42'` are reported, while
/// `'$count'`, `'$title\n$value'` and `''` are not. Every branch of `?:`,
/// `??` and `switch` expressions is checked.
///
/// Files in a package's test directories (`test`, `integration_test`,
/// `test_driver`, `testing`) are not checked, since tests often pass hardcoded
/// labels to find widgets by them.
class LocalizedSemanticsLabel() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'localized_semantics_label',
    'Screen readers read this hardcoded text as is, in a single language.',
    correctionMessage: 'Try using a localized string instead.',
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addArgumentList(this, _Visitor(this, context));
  }
}

const _labelParameters = {'semanticsLabel', 'semanticLabel'};

const _semanticsTypes = {
  'Semantics',
  'SemanticsProperties',
  'SemanticsHintOverrides',
  'CustomSemanticsAction',
};

const _semanticsTextParameters = {
  'label',
  'value',
  'increasedValue',
  'decreasedValue',
  'hint',
  'tooltip',
  'onTapHint',
  'onLongPressHint',
};

final _nonWhitespace = RegExp(r'\S');

class _Visitor(final AnalysisRule rule, final RuleContext context)
    extends SimpleAstVisitor<void> {
  @override
  void visitArgumentList(ArgumentList node) {
    if (context.isInTestDirectory) {
      return;
    }

    final isSemantics = switch (node.parent) {
      final Expression creation &&
          (InstanceCreationExpression() ||
              DotShorthandConstructorInvocation()) =>
        _semanticsTypes.any(
          (type) => isExpressionExactlyType(creation, type, 'flutter'),
        ),
      _ => false,
    };

    for (final argument in node.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;
      if (_labelParameters.contains(name) ||
          (isSemantics && _semanticsTextParameters.contains(name))) {
        _hardcodedStrings(argument.argumentExpression)
            .forEach(rule.reportAtNode);
      }
    }
  }
}

Iterable<StringLiteral> _hardcodedStrings(Expression expression) sync* {
  switch (expression) {
    case StringLiteral() when _containsText(expression):
      yield expression;
    case ParenthesizedExpression(:final expression):
      yield* _hardcodedStrings(expression);
    case ConditionalExpression(:final thenExpression, :final elseExpression):
      yield* _hardcodedStrings(thenExpression);
      yield* _hardcodedStrings(elseExpression);
    case BinaryExpression(
      operator: Token(type: .QUESTION_QUESTION),
      :final leftOperand,
      :final rightOperand,
    ):
      yield* _hardcodedStrings(leftOperand);
      yield* _hardcodedStrings(rightOperand);
    case SwitchExpression(:final cases):
      for (final switchCase in cases) {
        yield* _hardcodedStrings(switchCase.expression);
      }
  }
}

bool _containsText(StringLiteral literal) => switch (literal) {
  SimpleStringLiteral(:final value) => _nonWhitespace.hasMatch(value),
  AdjacentStrings(:final strings) => strings.any(_containsText),
  StringInterpolation(:final elements) =>
    elements.whereType<InterpolationString>().any(
      (element) => _nonWhitespace.hasMatch(element.value),
    ),
};
