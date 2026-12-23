import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/src/helpers/arguments.dart';
import 'package:leancode_lint/src/helpers/expressions.dart';
import 'package:leancode_lint/src/utils.dart';

/// Reports an `Icon` without a `semanticLabel` that is the only content of a
/// tappable widget without a label, for example
/// `IconButton(icon: Icon(Icons.close), onPressed: close)`. A screen reader
/// announces such a widget only as "button", or not at all.
///
/// The icon is reported when it is:
///
/// - the `icon` or `selectedIcon` of an `IconButton` without a `tooltip`
/// - the `child` of a `FloatingActionButton` without a `tooltip`
/// - the `child` of an `InkWell`, `InkResponse` or `GestureDetector` that
///   doesn't set `excludeFromSemantics: true`
///
/// This includes an icon picked in that slot by a `?:` or `switch` expression.
/// An empty string literal passed directly, such as `tooltip: ''`, counts as no
/// label.
///
/// It isn't reported when the tappable widget is wrapped, within the same
/// widget expression, in a `Tooltip` or in a `Semantics` with a `label`. Only
/// a wrapper reached through `child` arguments counts: one around a `Row` of
/// buttons, or a `ListTile` with a button in `leading`, doesn't.
class IconOnlyButtonRequiresLabel() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'icon_only_button_requires_label',
    "This icon is the only content of a '{0}', so screen readers have no "
        'label to announce for it.',
    correctionMessage:
        "Try setting the icon's 'semanticLabel', or a 'tooltip' if the widget "
        'has one.',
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

class const _TapTarget({
  required final Set<String> iconSlots,
  final String? labelParameter,
});

const _tapTargets = <String, _TapTarget>{
  'IconButton': .new(
    iconSlots: {'icon', 'selectedIcon'},
    labelParameter: 'tooltip',
  ),
  'FloatingActionButton': .new(iconSlots: {'child'}, labelParameter: 'tooltip'),
  'InkWell': .new(iconSlots: {'child'}),
  'InkResponse': .new(iconSlots: {'child'}),
  'GestureDetector': .new(iconSlots: {'child'}),
};

class _Visitor(final AnalysisRule rule, final RuleContext context)
    extends SimpleAstVisitor<void> {
  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!isExpressionExactlyType(node, 'Icon', 'flutter') ||
        _hasLabel(node.argumentList, 'semanticLabel')) {
      return;
    }

    if (_slotValue(node).parent case NamedArgument(
      name: Token(lexeme: final slot),
      parent: ArgumentList(parent: final InstanceCreationExpression target),
    )) {
      final match = _tapTargets.entries.firstWhereOrNull(
        (entry) =>
            entry.value.iconSlots.contains(slot) &&
            isExpressionExactlyType(target, entry.key, 'flutter'),
      );
      if (match case MapEntry(key: final name, value: final tapTarget)
          when !_isLabeledOrExcluded(target, tapTarget) &&
              !_isLabeledByAncestor(target)) {
        rule.reportAtNode(node.constructorName, arguments: [name]);
      }
    }
  }
}

/// The expression passed as an argument whose value can be [icon]: [icon]
/// itself, or a `?:` or `switch` expression or parentheses around it.
Expression _slotValue(Expression icon) => switch (icon.parent) {
  final ParenthesizedExpression parent => _slotValue(parent),
  final ConditionalExpression parent when parent.condition != icon =>
    _slotValue(parent),
  SwitchExpressionCase(:final expression, :final SwitchExpression parent)
      when expression == icon =>
    _slotValue(parent),
  _ => icon,
};

bool _isLabeledOrExcluded(
  InstanceCreationExpression target,
  _TapTarget tapTarget,
) {
  final arguments = target.argumentList;
  if (tapTarget.labelParameter case final labelParameter?
      when _hasLabel(arguments, labelParameter)) {
    return true;
  }
  return switch (namedArgumentValue(arguments, 'excludeFromSemantics')) {
    BooleanLiteral(value: true) => true,
    _ => false,
  };
}

/// Whether [expression] is an empty or whitespace-only string literal, looking
/// through parentheses.
bool _isBlank(Expression? expression) => switch (expression) {
  ParenthesizedExpression(:final expression) => _isBlank(expression),
  final StringLiteral literal => isBlankStringLiteral(literal),
  _ => false,
};

/// Whether [arguments] pass a label as [name]: anything but a missing
/// argument, `null` or an empty string literal such as `''`.
bool _hasLabel(ArgumentList arguments, String name) {
  final value = namedArgumentValue(arguments, name);
  return value != null && !_isBlank(value);
}

/// Whether [widget] is wrapped in a `Tooltip` or a labeled `Semantics`,
/// looking up through the `child` arguments of the widget expression it's part
/// of. The search stops at any other slot, such as `children` or a `ListTile`'s
/// `leading`: one label can't name several buttons.
bool _isLabeledByAncestor(InstanceCreationExpression widget) {
  for (AstNode? node = widget.parent; node != null; node = node.parent) {
    switch (node) {
      case InstanceCreationExpression()
          when isExpressionExactlyType(node, 'Tooltip', 'flutter'):
        // A `Tooltip` without a `message` has a `richMessage` instead.
        if (!_isBlank(namedArgumentValue(node.argumentList, 'message'))) {
          return true;
        }
      case InstanceCreationExpression()
          when isExpressionExactlyType(node, 'Semantics', 'flutter'):
        if (_hasLabel(node.argumentList, 'label')) {
          return true;
        }
      case InstanceCreationExpression() ||
          NamedArgument(name: Token(lexeme: 'child')) ||
          ArgumentList() ||
          ParenthesizedExpression() ||
          ConditionalExpression() ||
          SwitchExpressionCase() ||
          SwitchExpression():
        continue;
      default:
        return false;
    }
  }
  return false;
}
