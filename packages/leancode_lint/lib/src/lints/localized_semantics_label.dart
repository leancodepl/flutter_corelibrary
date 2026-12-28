import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/src/helpers/arguments.dart';
import 'package:leancode_lint/src/helpers/expressions.dart';
import 'package:leancode_lint/src/test_directories.dart';

/// Reports a string literal with hardcoded text that is passed as text for
/// screen readers, for example `Icon(Icons.close, semanticLabel: 'Close')`.
/// A screen reader reads it out exactly as written, in a single language, so
/// it should come from the app's localizations instead.
///
/// The rule checks:
///
/// - `semanticsLabel`, `semanticLabel` and `imageSemanticLabel` arguments of
///   any widget or function, which covers `Text`, `Icon`, `Image`,
///   `FadeInImage` and design system widgets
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
/// `test_driver`, `testing`, `patrol_test`) are not checked, since tests often
/// pass hardcoded labels to find widgets by them.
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

const _labelParameters = {
  'semanticsLabel',
  'semanticLabel',
  'imageSemanticLabel',
};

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
    if (context.isInAnyTestDirectory) {
      return;
    }

    final isSemantics = _semanticsTypes.any(
      (type) => isConstructorCallOf(node, type, 'flutter'),
    );

    for (final argument in node.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;
      if (_labelParameters.contains(name) ||
          (isSemantics && _semanticsTextParameters.contains(name))) {
        possibleStringLiterals(argument.argumentExpression)
            .where(_containsText)
            .forEach(rule.reportAtNode);
      }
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
