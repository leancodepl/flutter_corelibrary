import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/src/helpers.dart';

/// Reports an empty string literal, such as `''` or `' '`, passed as a label
/// for screen readers, for example `Image.asset(path, semanticLabel: '')`.
/// An empty label is never a clear way to hide something from screen readers:
///
/// - on an `Image`, screen readers still stop on the image, with nothing to
///   announce
/// - on a `Text`, it hides the text, which `ExcludeSemantics` says clearly
/// - on a `Semantics`, it does nothing: the child is still read
/// - on an `Icon`, it does nothing: an icon without a label is already hidden
/// - as the `tooltip` of a button, such as an `IconButton` or a
///   `PopupMenuButton`, it hides the hover tooltip but also leaves the button
///   without a label, since screen readers announce the tooltip
///
/// The rule checks `semanticsLabel`, `semanticLabel` and `tooltip` arguments of
/// any widget or function, and the `label` of `Semantics` and
/// `SemanticsProperties`. Every branch of `?:`, `??` and `switch` expressions
/// is checked. A `tooltip` isn't checked when the same call also passes a
/// non-empty `label`, as on a `NavigationDestination`: there `tooltip: ''` only
/// turns off the tooltip, and screen readers announce the label.
class AvoidEmptySemanticsLabel() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'avoid_empty_semantics_label',
    'An empty label leaves screen readers with nothing to announce.',
    correctionMessage:
        "Try removing it, or use 'ExcludeSemantics' or "
        "'excludeFromSemantics: true' to hide this from screen readers.",
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addArgumentList(this, _Visitor(this));
  }
}

const _labelParameters = {'semanticsLabel', 'semanticLabel', 'tooltip'};

const _semanticsTypes = {'Semantics', 'SemanticsProperties'};

class _Visitor(final AnalysisRule rule) extends SimpleAstVisitor<void> {
  @override
  void visitArgumentList(ArgumentList node) {
    final isSemantics = switch (node.parent) {
      final Expression creation &&
          (InstanceCreationExpression() ||
              DotShorthandConstructorInvocation()) =>
        _semanticsTypes.any(
          (type) => isExpressionExactlyType(creation, type, 'flutter'),
        ),
      _ => false,
    };

    final label = namedArgumentValue(node, 'label');
    final hasLabel =
        label != null &&
        !possibleStringLiterals(label).any(isBlankStringLiteral);

    for (final argument in node.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;
      if (name == 'tooltip' && hasLabel) {
        continue;
      }
      if (_labelParameters.contains(name) || (isSemantics && name == 'label')) {
        possibleStringLiterals(argument.argumentExpression)
            .where(isBlankStringLiteral)
            .forEach(rule.reportAtNode);
      }
    }
  }
}
