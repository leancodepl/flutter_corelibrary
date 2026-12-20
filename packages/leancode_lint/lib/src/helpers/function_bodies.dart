import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// Returns the expression of [body] if it is `=> expression` or
/// `{ return expression; }`.
Expression? maybeGetSingleReturnExpression(FunctionBody body) => switch (body) {
  ExpressionFunctionBody(:final expression) ||
  BlockFunctionBody(
    block: Block(statements: [ReturnStatement(:final expression?)]),
  ) => expression,
  _ => null,
};

/// Returns all return expressions of a function body, without those of
/// nested functions. A `return;` gives `null`.
List<Expression?> getAllReturnExpressions(FunctionBody body) => switch (body) {
  BlockFunctionBody(:final block) => _gatherReturnExpressions(block),
  ExpressionFunctionBody(:final expression) => [expression],
  EmptyFunctionBody() || NativeFunctionBody() => const [],
};

List<Expression?> _gatherReturnExpressions(Block block) {
  final visitor = _ReturnExpressionGatherer();
  block.visitChildren(visitor);
  return visitor._returnExpressions;
}

class _ReturnExpressionGatherer() extends GeneralizingAstVisitor<void> {
  final List<Expression?> _returnExpressions = [];

  @override
  void visitFunctionBody(FunctionBody node) {
    // stop recursing on a new function body, return statements will be from a different scope
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    _returnExpressions.add(node.expression);
  }
}
