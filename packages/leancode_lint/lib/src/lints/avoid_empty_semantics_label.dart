import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/src/helpers/arguments.dart';
import 'package:leancode_lint/src/helpers/expressions.dart';

/// Reports an empty string literal, such as `''` or `' '`, passed as a label
/// for screen readers, for example `Image.asset(path, semanticLabel: '')`.
/// An empty label is never a clear way to hide something from screen readers:
///
/// - on an `Image` or a `FadeInImage`, screen readers still stop on the image,
///   with nothing to announce
/// - on a `Text`, it hides the text, which `ExcludeSemantics` says clearly
/// - on a `Semantics`, it does nothing: the child is still read
/// - on an `Icon`, it does nothing: an icon without a label is already hidden
///
/// A `TextSpan` without a `recognizer` isn't checked: there
/// `semanticsLabel: ''` hides one piece of rich text, such as a decorative
/// bullet, and a span has no other way to do it. A span with a `recognizer` is
/// checked, since screen readers stop on it as a link.
///
/// The rule checks `semanticsLabel`, `semanticLabel` and `imageSemanticLabel`
/// arguments of any widget or function, and the `label` of `Semantics` and
/// `SemanticsProperties`. Every branch of `?:`, `??` and `switch` expressions
/// is checked. Test files are checked too.
///
/// A `tooltip` isn't checked: `tooltip: ''` leaves a button without a label
/// only when nothing else in it has one, and when a custom widget or a variable
/// is passed as its `child` or `icon`, the rule can't tell.
/// `icon_only_button_requires_label` reports
/// `IconButton(icon: Icon(Icons.close), tooltip: '')`.
class AvoidEmptySemanticsLabel() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'avoid_empty_semantics_label',
    'An empty label is not a clear way to hide this from screen readers.',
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

const _labelParameters = {
  'semanticsLabel',
  'semanticLabel',
  'imageSemanticLabel',
};

const _semanticsTypes = {'Semantics', 'SemanticsProperties'};

class _Visitor(final AnalysisRule rule) extends SimpleAstVisitor<void> {
  @override
  void visitArgumentList(ArgumentList node) {
    if (isConstructorCallOf(node, 'TextSpan', 'flutter') &&
        namedArgumentValue(node, 'recognizer') == null) {
      return;
    }
    final isSemantics = _semanticsTypes.any(
      (type) => isConstructorCallOf(node, type, 'flutter'),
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
