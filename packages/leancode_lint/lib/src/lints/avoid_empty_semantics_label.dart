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
/// is checked.
///
/// A `tooltip` isn't checked when the widget has another label, so that
/// `tooltip: ''` only turns off the tooltip:
///
/// - a `label` or `child` that screen readers can announce, such as
///   `NavigationDestination(label: l10n.home, tooltip: '')` or
///   `PopupMenuButton(child: Text(l10n.sort), tooltip: '')`. An empty string
///   or an `Icon` without a `semanticLabel` doesn't count.
/// - an `icon` created with a non-empty `semanticLabel`. Any other `icon`,
///   such as an `SvgPicture` or a variable, doesn't count.
/// - a `Tooltip` or a `Semantics` with a `label` wrapped around the widget,
///   the same way as in `icon_only_button_requires_label`
///
/// With `icon_only_button_requires_label` enabled too,
/// `IconButton(icon: Icon(Icons.close), tooltip: '')` is reported by both.
/// Test files are checked too.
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

const _contentParameters = {'label', 'child'};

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

    final labeledElsewhere =
        _contentParameters.any(
          (name) => switch (namedArgumentValue(node, name)) {
            final content? => _providesLabel(content),
            null => false,
          },
        ) ||
        switch (namedArgumentValue(node, 'icon')) {
          final icon? => _isLabeledIcon(icon),
          null => false,
        } ||
        switch (node.parent) {
          final Expression call => isLabeledByAncestor(call),
          _ => false,
        };

    for (final argument in node.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;
      if (name == 'tooltip' && labeledElsewhere) {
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

/// Whether [content], passed as the `label` or `child` next to a `tooltip`,
/// gives screen readers a label: anything but `null`, an empty string literal
/// or an `Icon` without a `semanticLabel`.
bool _providesLabel(Expression content) {
  if (possibleStringLiterals(content).any(isBlankStringLiteral)) {
    return false;
  }
  return switch (content) {
    ParenthesizedExpression(:final expression) => _providesLabel(expression),
    NullLiteral() => false,
    InstanceCreationExpression(:final argumentList)
        when isExpressionExactlyType(content, 'Icon', 'flutter') =>
      switch (namedArgumentValue(argumentList, 'semanticLabel')) {
        final label? => _providesLabel(label),
        null => false,
      },
    _ => true,
  };
}

/// Whether [icon], passed as the `icon` next to a `tooltip`, has its own
/// label: a widget such as `Icon` or a design system icon created with a
/// non-empty `semanticLabel` or `semanticsLabel`. Any other widget or a
/// variable is assumed to have none, since icons rarely do.
bool _isLabeledIcon(Expression icon) => switch (icon) {
  ParenthesizedExpression(:final expression) => _isLabeledIcon(expression),
  InstanceCreationExpression(:final argumentList) =>
    hasLabelArgument(argumentList, 'semanticLabel') ||
        hasLabelArgument(argumentList, 'semanticsLabel'),
  _ => false,
};
