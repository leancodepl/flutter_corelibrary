import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:leancode_lint/src/helpers/expressions.dart';
import 'package:leancode_lint/src/utils.dart';

/// Returns the value passed to the named argument [name] of [arguments], or
/// `null` when the argument is missing or is the `null` literal.
Expression? namedArgumentValue(ArgumentList arguments, String name) =>
    switch (arguments.arguments.whereType<NamedArgument>().firstWhereOrNull(
      (argument) => argument.name.lexeme == name,
    )) {
      NamedArgument(argumentExpression: NullLiteral()) || null => null,
      NamedArgument(:final argumentExpression) => argumentExpression,
    };

/// Whether [arguments] are passed to a constructor of [typeName] from
/// [packageName], called directly or as a dot shorthand such as `.new(...)`.
bool isConstructorCallOf(
  ArgumentList arguments,
  String typeName,
  String packageName,
) => switch (arguments.parent) {
  final Expression call &&
      (InstanceCreationExpression() || DotShorthandConstructorInvocation()) =>
    isExpressionExactlyType(call, typeName, packageName),
  _ => false,
};

/// Checks whether an instance creation uses only the specified named parameter.
///
/// Returns true when the [node] has:
/// - Only one relevant named argument whose name equals [parameter]
/// - The argument value is not a null literal and the argument type is not
///   nullable (i.e. not `T?`)
/// - No other arguments are present, except those explicitly listed in
///   [ignoredParameters]
///
/// Otherwise returns false.
bool isInstanceCreationExpressionOnlyUsingParameter(
  InstanceCreationExpression node, {
  required String parameter,
  Set<String> ignoredParameters = const {},
}) {
  var hasParameter = false;

  for (final argument in node.argumentList.arguments) {
    if (argument case NamedArgument(
      name: Token(lexeme: final argumentName),
      :final argumentExpression,
    )) {
      if (ignoredParameters.contains(argumentName)) {
        continue;
      } else if (argumentName == parameter &&
          argumentExpression is! NullLiteral &&
          argumentExpression.staticType?.nullabilitySuffix != .question) {
        hasParameter = true;
      } else {
        // Other named arguments are not allowed
        return false;
      }
    } else {
      // Other arguments are not allowed
      return false;
    }
  }
  return hasParameter;
}
