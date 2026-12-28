import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:leancode_lint/src/type_checker.dart';

/// Whether the static type of [expression] is exactly [typeName] from
/// [packageName], not a subtype.
bool isExpressionExactlyType(
  Expression expression,
  String typeName,
  String packageName,
) {
  if (expression.staticType case final type?) {
    return TypeChecker.fromName(
      typeName,
      packageName: packageName,
    ).isExactlyType(type);
  }
  return false;
}

/// The string literals that [expression] can evaluate to: [expression] itself,
/// or a branch of a `?:`, `??` or `switch` expression, looking through
/// parentheses.
Iterable<StringLiteral> possibleStringLiterals(Expression expression) sync* {
  switch (expression) {
    case StringLiteral():
      yield expression;
    case ParenthesizedExpression(:final expression):
      yield* possibleStringLiterals(expression);
    case ConditionalExpression(:final thenExpression, :final elseExpression):
      yield* possibleStringLiterals(thenExpression);
      yield* possibleStringLiterals(elseExpression);
    case BinaryExpression(
      operator: Token(type: .QUESTION_QUESTION),
      :final leftOperand,
      :final rightOperand,
    ):
      yield* possibleStringLiterals(leftOperand);
      yield* possibleStringLiterals(rightOperand);
    case SwitchExpression(:final cases):
      for (final switchCase in cases) {
        yield* possibleStringLiterals(switchCase.expression);
      }
  }
}

/// Whether [literal] is empty or only whitespace, such as `''` or `' '`. A
/// literal with an interpolation is never blank.
bool isBlankStringLiteral(StringLiteral literal) => switch (literal) {
  SimpleStringLiteral(:final value) => value.trim().isEmpty,
  AdjacentStrings(:final strings) => strings.every(isBlankStringLiteral),
  StringInterpolation() => false,
};
