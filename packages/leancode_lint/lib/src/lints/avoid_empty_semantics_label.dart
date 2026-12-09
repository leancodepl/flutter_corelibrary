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
///
/// A `TextSpan` without a `recognizer` isn't checked: there
/// `semanticsLabel: ''` hides one piece of rich text, such as a decorative
/// bullet, and a span has no other way to do it. A span with a `recognizer` is
/// checked, since screen readers stop on it as a link.
///
/// The rule checks `semanticsLabel` and `semanticLabel` arguments of any widget
/// or function, and the `label` of `Semantics` and `SemanticsProperties`.
/// Every branch of `?:`, `??` and `switch` expressions is checked. Test files
/// are checked too.
///
/// A `tooltip` isn't checked: whether `tooltip: ''` leaves a button without a
/// label depends on what else the button shows, which the rule can't see.
/// `icon_only_button_requires_label` reports
/// `IconButton(icon: Icon(Icons.close), tooltip: '')`.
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

const _labelParameters = {'semanticsLabel', 'semanticLabel'};

const _semanticsTypes = {'Semantics', 'SemanticsProperties'};

class _Visitor(final AnalysisRule rule) extends SimpleAstVisitor<void> {
  @override
  void visitArgumentList(ArgumentList node) {
    final creation = switch (node.parent) {
      final Expression creation &&
          (InstanceCreationExpression() ||
              DotShorthandConstructorInvocation()) =>
        creation,
      _ => null,
    };
    if (creation != null &&
        isExpressionExactlyType(creation, 'TextSpan', 'flutter') &&
        namedArgumentValue(node, 'recognizer') == null) {
      return;
    }
    final isSemantics =
        creation != null &&
        _semanticsTypes.any(
          (type) => isExpressionExactlyType(creation, type, 'flutter'),
        );

    for (final argument in node.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;
      if (_labelParameters.contains(name) || (isSemantics && name == 'label')) {
        possibleStringLiterals(argument.argumentExpression)
            .where(isBlankStringLiteral)
            .forEach(rule.reportAtNode);
      }
    }
  }
}
