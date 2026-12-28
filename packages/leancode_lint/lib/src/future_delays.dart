import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:leancode_lint/src/type_checker.dart';

/// Returns the duration passed to [node] when it is a `Future.delayed` that
/// only waits: its computation is omitted or is the `null` literal.
///
/// Returns `null` for any other node, and for a future whose type
/// argument is not a top type, such as `Future<int?>.delayed(duration)`: other
/// ways of waiting return a `Future<void>` or a `Future<dynamic>`, which are not
/// assignable to it.
Expression? durationOfPlainDelay(AstNode node) {
  final (constructor, arguments) = switch (node) {
    InstanceCreationExpression(:final constructorName, :final argumentList) => (
      constructorName.element,
      argumentList.arguments,
    ),
    DotShorthandConstructorInvocation(:final element, :final argumentList) => (
      element,
      argumentList.arguments,
    ),
    _ => (null, null),
  };

  if (constructor?.name != 'delayed') {
    return null;
  }
  if (node
      case Expression(
        staticType: InterfaceType(
          isDartAsyncFuture: true,
          typeArguments: [final valueType],
        ),
      )
      when _isTopType(valueType)) {
    return switch (arguments) {
      [final Expression duration] ||
      [final Expression duration, NullLiteral()] => duration,
      _ => null,
    };
  }
  return null;
}

bool _isTopType(DartType type) =>
    type is VoidType ||
    type is DynamicType ||
    (type.isDartCoreObject && type.nullabilitySuffix == .question);

/// Whether the result of [future] can't be used: its type is `Future<void>`, or
/// it's awaited or called in a statement of its own.
///
/// Only then can it be replaced with a `Future<void>`. Elsewhere, a
/// `Future<dynamic>` or `Future<Object?>` may have its result used, for example
/// as an element of the list passed to `Future.wait`.
bool isFutureResultUnused(Expression future) {
  if (future.staticType case InterfaceType(typeArguments: [VoidType()])) {
    return true;
  }
  final parent = future.parent;
  return parent is ExpressionStatement ||
      (parent is AwaitExpression && parent.parent is ExpressionStatement);
}

const _duration = TypeChecker.fromName('Duration', packageName: 'dart:core');

/// Whether [expression] is written as a zero duration: `Duration.zero`, or a
/// `Duration` constructor with no arguments or only zeros, such as
/// `Duration(seconds: 0)`.
bool isZeroDuration(Expression expression) => switch (expression) {
  PrefixedIdentifier(identifier: final name) ||
  PropertyAccess(propertyName: final name) ||
  DotShorthandPropertyAccess(
    propertyName: final name,
  ) => name.name == 'zero' && _isDurationMember(name.element),
  InstanceCreationExpression(
    constructorName: ConstructorName(:final element),
    :final argumentList,
  ) ||
  DotShorthandConstructorInvocation(:final element, :final argumentList) =>
    _isDurationMember(element) && argumentList.arguments.every(_isZeroArgument),
  _ => false,
};

bool _isDurationMember(Element? element) => switch (element?.enclosingElement) {
  final type? => _duration.isExactly(type),
  null => false,
};

bool _isZeroArgument(Argument argument) => switch (argument) {
  NamedArgument(argumentExpression: IntegerLiteral(value: 0)) => true,
  _ => false,
};
