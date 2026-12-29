import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:leancode_lint/src/helpers/arguments.dart';
import 'package:leancode_lint/src/helpers/widgets.dart';
import 'package:leancode_lint/src/type_checker.dart';

extension HookRegistryExtensions on RuleVisitorRegistry {
  /// Calls [listener] with the body of every hook builder function (the
  /// `builder` of a `HookBuilder` or `HookConsumer`) and of the `build` method
  /// of every hook widget (a subclass of `HookWidget` or `HookConsumerWidget`).
  ///
  /// With [isExactly], only widgets that extend one of these classes directly
  /// count. The diagnostic node is the constructor name for a builder, and the
  /// class, or with [isExactly] its superclass, for a widget.
  void addHookWidgetBody(
    AnalysisRule rule,
    void Function(FunctionBody node, AstNode diagnosticNode) listener, {
    bool isExactly = false,
  }) {
    final visitor = _HookWidgetBodyVisitor(listener, isExactly);
    addInstanceCreationExpression(rule, visitor);
    addClassDeclaration(rule, visitor);
  }
}

/// Returns the hook calls in [node], such as `useState()`, without those in
/// nested hook builders, which have hook contexts of their own.
List<InvocationExpression> getAllInnerHookExpressions(AstNode node) {
  final visitor = _HookExpressionsGatherer();
  node.accept(visitor);
  return visitor._hookExpressions;
}

/// Returns the body of the `builder` function of [node] if it creates a
/// `HookBuilder` or `HookConsumer`.
FunctionBody? _hookBuilderBody(InstanceCreationExpression node) {
  final classElement = node.constructorName.type.element;
  if (classElement == null) {
    return null;
  }

  final isHookBuilder = const TypeChecker.any([
    .fromName('HookBuilder', packageName: 'flutter_hooks'),
    .fromName('HookConsumer', packageName: 'hooks_riverpod'),
  ]).isExactly(classElement);
  if (!isHookBuilder) {
    return null;
  }

  return switch (namedArgumentValue(node.argumentList, 'builder')) {
    FunctionExpression(:final body) => body,
    _ => null,
  };
}

class _HookExpressionsGatherer() extends GeneralizingAstVisitor<void> {
  final List<InvocationExpression> _hookExpressions = [];

  // use + upper case letter to avoid cases like "user"
  static final _isHookRegex = RegExp('^_?use[0-9A-Z]');

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    switch (_hookBuilderBody(node)) {
      case null:
        // It is not a hook builder, let's continue searching
        return super.visitInstanceCreationExpression(node);
      case final _:
        // this is a hook builder, so it has a new hook context for used hooks: stop recursing
        return;
    }
  }

  @override
  void visitInvocationExpression(InvocationExpression node) {
    if (_isHookRegex.hasMatch(node.beginToken.lexeme)) {
      _hookExpressions.add(node);
    }

    super.visitInvocationExpression(node);
  }
}

class _HookWidgetBodyVisitor(
  final void Function(FunctionBody node, AstNode diagnosticNode) listener,
  final bool isExactly,
) extends SimpleAstVisitor<void> {
  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (_hookBuilderBody(node) case final body?) {
      listener(body, node.constructorName);
    }
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element == null) {
      return;
    }

    const checker = TypeChecker.any([
      .fromName('HookWidget', packageName: 'flutter_hooks'),
      .fromName('HookConsumerWidget', packageName: 'hooks_riverpod'),
    ]);

    final AstNode diagnosticNode;
    if (isExactly) {
      final superclass = node.extendsClause?.superclass;
      final superclassElement = superclass?.element;
      if (superclass == null || superclassElement == null) {
        return;
      }

      final isDirectHookWidget = checker.isExactly(superclassElement);
      if (!isDirectHookWidget) {
        return;
      }
      diagnosticNode = superclass;
    } else {
      final isHookWidget = checker.isSuperOf(element);
      if (!isHookWidget) {
        return;
      }
      diagnosticNode = node;
    }

    final buildMethod = getBuildMethod(node);
    if (buildMethod == null) {
      return;
    }

    listener(buildMethod.body, diagnosticNode);
  }
}
