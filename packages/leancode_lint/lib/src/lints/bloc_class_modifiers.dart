import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/src/bloc_utils.dart';

/// Requires state, event and presentation event classes of a Bloc or Cubit to
/// be `sealed` if they have subtypes, and `final` otherwise.
class BlocClassModifiers() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'bloc_class_modifiers',
    'The class {0} should be {1}.',
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addClassDeclaration(this, _Visitor(this, context));
  }
}

class _Visitor(final AnalysisRule rule, final RuleContext context)
    extends SimpleAstVisitor<void> {
  late final _blocRelatedClasses = BlocRelatedClasses(context);

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    // A `mixin class` can be neither `sealed` nor `final`.
    if (node.mixinKeyword != null) {
      return;
    }

    final element = node.declaredFragment?.element;
    if (element == null || !_blocRelatedClasses.contains(element)) {
      return;
    }

    final (keyword, modifier) = _hasSubtypes(element)
        ? (node.sealedKeyword, 'sealed')
        : (node.finalKeyword, 'final');
    if (keyword != null) {
      return;
    }

    final className = node.namePart.typeName;
    rule.reportAtToken(className, arguments: [className.lexeme, modifier]);
  }

  bool _hasSubtypes(InterfaceElement element) =>
      <InterfaceElement>[
        ...element.library.classes,
        ...element.library.enums,
      ].any(
        (other) =>
            other != element && other.thisType.asInstanceOf(element) != null,
      );
}
