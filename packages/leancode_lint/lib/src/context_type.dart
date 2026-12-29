import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/type_provider.dart';
// The analyzer keeps the context types it infers function bodies and pattern
// declarations against on these nodes, with no public getter.
// ignore: implementation_imports
import 'package:analyzer/src/dart/ast/ast.dart'
    show
        FunctionBodyImpl,
        PatternAssignmentImpl,
        PatternVariableDeclarationImpl;
// Those context types can contain the unknown type `_`, which has no public
// equivalent.
// ignore: implementation_imports
import 'package:analyzer/src/dart/element/type_schema.dart'
    show UnknownInferredType;

/// Returns the context type of [node], or `null` if it has none or it cannot
/// be determined. The analyzer only stores the context types of function
/// bodies and pattern declarations, so for the rest this walks up the
/// parents of [node].
///
/// A type parameter in a parameter's type must be determined by something
/// other than the argument: explicit type arguments, the receiver
/// (`styles.add(x)` on a `List<Style>`), or the context type of the
/// invocation. A collection literal's elements get a context type from
/// `FutureOr<T>`, a record or function literal's do not. Without a context
/// type, the right operand of `??` gets the type of the left one.
DartType? contextTypeOf(Expression node) => switch (node.parent) {
  // A dot shorthand that is the right operand of `==` or `!=` is looked up in
  // the type of the left operand. The language does this only for the
  // operand itself, so an expression nested in it, such as a record field or
  // a parenthesized or awaited expression, gets no context type from it.
  BinaryExpression(
    :final leftOperand,
    :final rightOperand,
    operator: Token(type: .EQ_EQ || .BANG_EQ),
  )
      when rightOperand == node =>
    leftOperand.staticType,
  RelationalPattern(operator: Token(type: .EQ_EQ || .BANG_EQ)) && final pattern
      when pattern.operand == node =>
    pattern.matchedValueType,
  _ => _contextTypeOf(node),
};

/// Returns the context type of [node] as the language infers it, without the
/// special case of [contextTypeOf] for the operand of `==` and `!=`.
DartType? _contextTypeOf(Expression node) {
  final parent = node.parent;
  return switch (parent) {
    // Arguments of invocations, `super(...)`, `this(...)`, and enum values.
    // The argument of an extension override gets the extended type, unless
    // it infers the extension's type arguments.
    ArgumentList(
      parent: ExtensionOverride(:final element, :final typeArguments) &&
          final override,
    ) =>
      element.typeParameters.isEmpty || typeArguments != null
          ? override.extendedType
          : null,
    ArgumentList(parent: final invocation?) => _parameterType(
      node.correspondingParameter,
      invocation,
    ),
    NamedArgument(
      :final argumentExpression,
      parent: ArgumentList(parent: final invocation?),
    )
        when argumentExpression == node =>
      _parameterType(parent.correspondingParameter, invocation),
    IndexExpression(:final index) when index == node => _parameterType(
      node.correspondingParameter,
      parent,
    ),

    // Declarations and assignments.
    VariableDeclaration(
      :final initializer,
      parent: final VariableDeclarationList list,
    )
        when initializer == node =>
      list.type?.type ?? _overriddenFieldType(parent),
    ConstructorFieldInitializer(
      :final expression,
      fieldName: SimpleIdentifier(element: VariableElement(:final type)),
    )
        when expression == node =>
      type,
    // An untyped parameter of a primary constructor, other than `this.x` or
    // `super.x`, gets its type from its default value, so the default value
    // has no context type.
    FormalParameterDefaultClause(
      :final value,
      parent: final FormalParameter parameter,
    )
        when value == node =>
      parameter is RegularFormalParameter &&
              !parameter.isExplicitlyTyped &&
              parameter.parent?.parent is PrimaryConstructorDeclaration
          ? null
          : parameter.declaredFragment?.element.type,
    PatternVariableDeclarationImpl(:final expression, :final patternTypeSchema)
        when expression == node =>
      _known(patternTypeSchema),
    PatternAssignmentImpl(:final expression, :final patternTypeSchema)
        when expression == node =>
      _known(patternTypeSchema),
    AssignmentExpression(
      :final rightHandSide,
      operator: Token(type: .EQ || .QUESTION_QUESTION_EQ),
    )
        when rightHandSide == node =>
      parent.writeType,
    // A compound assignment, such as `+=`, uses the operator's parameter.
    AssignmentExpression(:final rightHandSide) when rightHandSide == node =>
      _parameterType(node.correspondingParameter, parent),

    // Function bodies.
    // The analyzer stores these: the declared return type (`FutureOr<T>` in an
    // `async` body, `T` of `Iterable<T>` or `Stream<T>` in a generator), and
    // none for a function without a declared return type or a function type
    // context.
    ReturnStatement(:final expression) when expression == node =>
      _bodyContextType(parent.thisOrAncestorOfType<FunctionBody>()),
    ExpressionFunctionBody(:final expression) when expression == node =>
      _bodyContextType(parent),
    YieldStatement(:final expression, :final star) when expression == node =>
      switch (parent.thisOrAncestorOfType<FunctionBody>()) {
        final body? when star == null => _bodyContextType(body),
        final body? => switch ((
          _bodyContextType(body),
          _typeProviderOf(node),
        )) {
          (final element?, final typeProvider?) =>
            body.isAsynchronous
                ? typeProvider.streamType(element)
                : typeProvider.iterableType(element),
          _ => null,
        },
        null => null,
      },

    // Operators.
    // Without a context type, the right operand of `??` gets the type of the
    // left one, but `_contextTypeOf` also returns `null` for a context type it
    // cannot determine, so this is only done where there is surely none.
    BinaryExpression(
      :final leftOperand,
      :final rightOperand,
      operator: Token(type: .QUESTION_QUESTION),
    ) =>
      _contextTypeOf(parent) ??
          (rightOperand == node && _hasNoContext(parent)
              ? leftOperand.staticType
              : null),
    BinaryExpression(operator: Token(type: .AMPERSAND_AMPERSAND || .BAR_BAR)) ||
    PrefixExpression(operator: Token(type: .BANG)) => _boolType(node),
    BinaryExpression(:final rightOperand) when rightOperand == node =>
      _parameterType(node.correspondingParameter, parent),

    // Conditions.
    IfStatement(expression: final condition, caseClause: null) ||
    IfElement(expression: final condition, caseClause: null) ||
    WhileStatement(:final condition) ||
    DoStatement(:final condition) ||
    Assertion(:final condition) ||
    ConditionalExpression(:final condition) ||
    WhenClause(
      expression: final condition,
    ) when condition == node => _boolType(node),
    ForParts(:final condition?) when condition == node => _boolType(node),

    // Patterns.
    ConstantPattern(:final expression) when expression == node =>
      parent.matchedValueType,
    RelationalPattern(:final operand, :final element?) when operand == node =>
      element.formalParameters.firstOrNull?.type,

    // Expressions that pass their own context type on.
    final ParenthesizedExpression wrapper => _contextTypeOf(wrapper),
    // `await e` in a context of type `K` gives `e` the context `FutureOr<K>`.
    final AwaitExpression await_ => switch (_contextTypeOf(await_)) {
      final context? => _typeProviderOf(node)?.futureOrType(context),
      null => null,
    },
    CascadeExpression(:final target) when target == node => _contextTypeOf(
      parent,
    ),
    ConditionalExpression(:final thenExpression, :final elseExpression)
        when thenExpression == node || elseExpression == node =>
      _contextTypeOf(parent),
    SwitchExpressionCase(
      :final expression,
      parent: final SwitchExpression switch_,
    )
        when expression == node =>
      _contextTypeOf(switch_),

    // Records.
    RecordLiteral() => _recordFieldType(parent, node),
    RecordLiteralNamedField(parent: final RecordLiteral record) =>
      _recordFieldType(record, parent),

    // Collections.
    final ListLiteral list => _elementTypeOf(list, 0),
    SetOrMapLiteral(isSet: true) && final set => _elementTypeOf(set, 0),
    MapLiteralEntry(:final key, :final value)
        when key == node || value == node =>
      _collectionElementTypeOf(parent, key == node ? 0 : 1),
    IfElement(:final thenElement, :final elseElement)
        when thenElement == node || elseElement == node =>
      _collectionElementTypeOf(parent, 0),
    ForElement(:final body) when body == node => _collectionElementTypeOf(
      parent,
      0,
    ),
    NullAwareElement(:final value) when value == node =>
      _collectionElementTypeOf(parent, 0),
    SpreadElement(:final expression) when expression == node => _spreadTypeOf(
      parent,
    ),
    ForEachParts(:final iterable) when iterable == node => _iterableTypeOf(
      parent,
    ),
    _ => null,
  };
}

/// Returns the type of [parameter] in [invocation]. If the declared type of
/// the parameter contains type parameters that the invocation infers (those
/// of a generic function or method, and the class type parameters of a
/// constructor), they must be determined by something other than the
/// argument: by explicit type arguments, or by the context type of
/// [invocation], matched against the declared return type the way inference
/// does it, which then has to give each of them its inferred type
/// (`T same<T>(T value)` called as `Style f() => same(.plain)`, or
/// `Future.value(.plain)` in a context of type `FutureOr<Style>`). Type
/// parameters determined by the receiver
/// (`styles.add(.plain)` on a `List<Style>`) or by the enclosing declaration
/// are already substituted or fixed. Otherwise returns `null`.
DartType? _parameterType(
  FormalParameterElement? parameter,
  AstNode invocation,
) {
  if (parameter == null) {
    return null;
  }
  final mentioned = _typeParametersIn(parameter.baseElement.type);
  if (mentioned.isEmpty ||
      invocation is! Expression ||
      _hasTypeArguments(invocation)) {
    // In `super(...)`, `this(...)`, and enum values, the class type
    // parameters are fixed.
    return parameter.type;
  }
  // The parameter belongs to a declaration, or for an instance member of a
  // generic type, to the member's type with the receiver's type arguments
  // substituted, which the analyzer stores as the type of the member name.
  final (
    inferred,
    returnType,
  ) = switch (parameter.baseElement.enclosingElement) {
    final ConstructorElement constructor => (
      constructor.enclosingElement.typeParameters,
      constructor.baseElement.returnType,
    ),
    final ExecutableElement function => (
      function.typeParameters,
      function.baseElement.returnType,
    ),
    _ => switch (_calleeTypeOf(invocation)) {
      final FunctionType callee
          when callee.formalParameters.contains(parameter.baseElement) =>
        (callee.typeParameters, callee.returnType),
      // A parameter of a function type that is not generic, such as the
      // type of a callback field, with type parameters of the enclosing
      // class or function.
      _
          when mentioned.every(
            (typeParameter) =>
                typeParameter.enclosingElement is InterfaceElement ||
                typeParameter.enclosingElement is ExecutableElement,
          ) =>
        (const <TypeParameterElement>[], null),
      _ => (null, null),
    },
  };
  if (inferred == null) {
    return null;
  }
  final byContext = mentioned.intersection(inferred.toSet());
  if (byContext.isEmpty) {
    return parameter.type;
  }
  final context = _contextTypeOf(invocation);
  final staticType = invocation.staticType;
  if (returnType == null || context == null || staticType == null) {
    return null;
  }
  final fromContext = _matchTypeParameters(returnType, context);
  final fromType = _matchTypeParameters(returnType, staticType);
  // The context can give `FutureOr<X>` or `X?` where inference ends at `X`,
  // which only adds `FutureOr` or `?` to the argument's context type.
  final pinned = byContext.every(
    (typeParameter) =>
        fromContext[typeParameter] != null &&
        _unwrapped(fromContext[typeParameter]) ==
            _unwrapped(fromType[typeParameter]),
  );
  return pinned ? parameter.type : null;
}

/// Returns the types that the type parameters in [declared] get when it is
/// matched against [actual], like inference matches a declared return type
/// against a context type: `T` in `Future<T>` gets `X` from `Future<X>`,
/// `FutureOr<X>` or `Future<X>?`, and from a supertype, `E` in `List<E>`
/// gets `X` from `Iterable<X>`.
Map<TypeParameterElement, DartType> _matchTypeParameters(
  DartType declared,
  DartType actual, [
  Map<TypeParameterElement, DartType>? matches,
]) {
  final result = matches ?? {};
  switch (declared) {
    case TypeParameterType(:final element, :final nullabilitySuffix):
      result.putIfAbsent(
        element,
        () => nullabilitySuffix == .question ? _nonNull(actual) : actual,
      );
    case InterfaceType(:final typeArguments):
      final match = _nonNull(actual);
      if (match is! InterfaceType) {
        break;
      }
      if (match.isDartAsyncFutureOr && !declared.isDartAsyncFutureOr) {
        // `Future<T>` is a subtype of `FutureOr<X>` through `Future<X>`, any
        // other type through `X`.
        final value = match.typeArguments.single;
        if (declared.isDartAsyncFuture) {
          _matchTypeParameters(typeArguments.single, value, result);
        } else {
          _matchTypeParameters(declared, value, result);
        }
        break;
      }
      final view = declared.asInstanceOf(match.element);
      if (view == null) {
        break;
      }
      for (final (index, argument) in view.typeArguments.indexed) {
        _matchTypeParameters(argument, match.typeArguments[index], result);
      }
    default:
      break;
  }
  return result;
}

/// Returns the type of the function that [invocation] calls, before its
/// type arguments are inferred.
DartType? _calleeTypeOf(Expression invocation) => switch (invocation) {
  MethodInvocation(:final methodName) => methodName.staticType,
  FunctionExpressionInvocation(:final function) => function.staticType,
  DotShorthandInvocation(:final memberName) => memberName.staticType,
  _ => null,
};

/// Whether [invocation] has explicit type arguments, which determine all
/// the type parameters that its arguments could otherwise infer.
bool _hasTypeArguments(Expression invocation) => switch (invocation) {
  InvocationExpression(typeArguments: _?) => true,
  InstanceCreationExpression(
    constructorName: ConstructorName(type: NamedType(typeArguments: _?)),
  ) =>
    true,
  _ => false,
};

/// Returns the type parameters that [type] refers to.
Set<TypeParameterElement> _typeParametersIn(DartType type) => switch (type) {
  TypeParameterType(:final element) => {element},
  InterfaceType(:final typeArguments) => {
    for (final argument in typeArguments) ..._typeParametersIn(argument),
  },
  FunctionType(:final returnType, :final formalParameters) => {
    ..._typeParametersIn(returnType),
    for (final parameter in formalParameters)
      ..._typeParametersIn(parameter.type),
  },
  RecordType(:final positionalFields, :final namedFields) => {
    for (final field in positionalFields) ..._typeParametersIn(field.type),
    for (final field in namedFields) ..._typeParametersIn(field.type),
  },
  _ => const {},
};

/// Returns the type of the field declared by [declaration] if the field has
/// no type annotation and overrides an inherited member, so its type, and
/// the context type of its initializer, is the inherited member's type.
DartType? _overriddenFieldType(VariableDeclaration declaration) {
  final field = declaration.declaredFragment?.element;
  if (field is! FieldElement || field.isStatic) {
    return null;
  }
  final name = field.name;
  final owner = field.enclosingElement;
  if (name == null || owner is! InterfaceElement) {
    return null;
  }
  // Static members are not inherited, and neither are private members of
  // another library.
  bool isInherited(ExecutableElement? member) =>
      member != null &&
      !member.isStatic &&
      (!member.isPrivate || member.library == owner.library);
  final overrides = owner.allSupertypes.any(
    (supertype) =>
        isInherited(supertype.getGetter(name)) ||
        isInherited(supertype.getSetter(name)),
  );
  return overrides ? field.type : null;
}

/// Returns the context type that the analyzer inferred [body] against.
DartType? _bodyContextType(FunctionBody? body) => switch (body) {
  FunctionBodyImpl(:final bodyContext?) => _known(bodyContext.contextType),
  _ => null,
};

/// Returns [type], or `null` for the unknown type `_` of a type schema.
DartType? _known(DartType? type) => type is UnknownInferredType ? null : type;

/// Whether [expression] surely has no context type: the language does not
/// give one to an untyped variable's initializer, an expression statement,
/// an interpolation, the operand of `as` and `is`, a matched value, the
/// receiver of a member access, or the left operand of `??` without one.
bool _hasNoContext(Expression expression) => switch (expression.parent) {
  final ParenthesizedExpression parent => _hasNoContext(parent),
  // The left operand of `??` gets the context type of the whole expression.
  BinaryExpression(
        :final leftOperand,
        operator: Token(type: .QUESTION_QUESTION),
      ) &&
      final parent =>
    leftOperand == expression && _hasNoContext(parent),
  VariableDeclaration(
    :final initializer,
    parent: VariableDeclarationList(type: null),
  ) =>
    initializer == expression,
  ExpressionStatement() || InterpolationExpression() => true,
  AsExpression(expression: final operand) ||
  IsExpression(expression: final operand) ||
  SwitchExpression(expression: final operand) ||
  SwitchStatement(expression: final operand) ||
  IfStatement(expression: final operand, caseClause: _?) ||
  IfElement(expression: final operand, caseClause: _?) ||
  PropertyAccess(target: final operand?) ||
  MethodInvocation(target: final operand?) ||
  IndexExpression(target: final operand?) => operand == expression,
  _ => false,
};

/// Returns the type of [field] in [record], from the record's context type.
DartType? _recordFieldType(RecordLiteral record, RecordLiteralField field) {
  // Unlike a collection literal, a record literal gets no context from
  // `FutureOr<R>`.
  final context = switch (_contextTypeOf(record)) {
    final type? => _nonNull(type),
    null => null,
  };
  if (context is! RecordType) {
    return null;
  }
  return switch (field) {
    RecordLiteralNamedField(:final name) =>
      context.namedFields
          .where((named) => named.name == name.lexeme)
          .firstOrNull
          ?.type,
    _ =>
      context.positionalFields
          .elementAtOrNull(
            record.fields
                .where((field) => field is! RecordLiteralNamedField)
                .toList()
                .indexOf(field),
          )
          ?.type,
  };
}

/// Returns the context type that [pattern] gives the value it is matched
/// against in a `for`-`in` loop, or `null` if it gives none or it cannot be
/// determined. The analyzer only stores this for pattern declarations and
/// assignments.
DartType? _patternSchemaOf(DartPattern pattern) => switch (pattern) {
  DeclaredVariablePattern(type: final type?) ||
  WildcardPattern(type: final type?) => type.type,
  AssignedVariablePattern(element: VariableElement(:final type)) => type,
  ParenthesizedPattern(:final pattern) => _patternSchemaOf(pattern),
  // A generic type without type arguments is inferred from the value.
  ObjectPattern(
    type: NamedType(
      typeArguments: null,
      type: InterfaceType(typeArguments: [_, ...]),
    ),
  ) =>
    null,
  ObjectPattern(:final type) => type.type,
  ListPattern(typeArguments: _?, :final requiredType) ||
  MapPattern(typeArguments: _?, :final requiredType) => requiredType,
  final RecordPattern record => _recordSchemaOf(record),
  _ => null,
};

/// Returns the record type that [pattern] gives the value it is matched
/// against, with `dynamic` for the fields that give no context type.
RecordType? _recordSchemaOf(RecordPattern pattern) {
  final typeProvider = _typeProviderOf(pattern);
  if (typeProvider == null) {
    return null;
  }
  DartType schemaOf(PatternField field) =>
      _patternSchemaOf(field.pattern) ?? typeProvider.dynamicType;
  return RecordType(
    positional: [
      for (final field in pattern.fields)
        if (field.name == null) schemaOf(field),
    ],
    named: {
      for (final field in pattern.fields)
        if ((field.name, field.effectiveName) case (_?, final name?))
          name: schemaOf(field),
    },
    nullabilitySuffix: .none,
  );
}

/// Returns the list, set, or map literal that [element] is in, directly or
/// inside `if` and `for` elements.
TypedLiteral? _enclosingLiteralOf(CollectionElement element) =>
    switch (element.parent) {
      final ListLiteral list => list,
      final SetOrMapLiteral setOrMap => setOrMap,
      final IfElement outer => _enclosingLiteralOf(outer),
      final ForElement outer => _enclosingLiteralOf(outer),
      _ => null,
    };

/// Returns the context type of [element] (for a map entry, of its key for
/// [index] 0, or of its value for [index] 1).
DartType? _collectionElementTypeOf(CollectionElement element, int index) =>
    switch (_enclosingLiteralOf(element)) {
      final literal? => _elementTypeOf(literal, index),
      null => null,
    };

/// Returns the context type of the expression spread by [spread]:
/// `Iterable<E>` in a list or set of `E`, or `Map<K, V>` in a map.
DartType? _spreadTypeOf(SpreadElement spread) {
  final typeProvider = _typeProviderOf(spread);
  final literal = _enclosingLiteralOf(spread);
  if (typeProvider == null || literal == null) {
    return null;
  }
  if (literal is SetOrMapLiteral && literal.isMap) {
    final (key, value) = (
      _elementTypeOf(literal, 0),
      _elementTypeOf(literal, 1),
    );
    return key == null || value == null
        ? null
        : typeProvider.mapType(key, value);
  }
  return switch (_elementTypeOf(literal, 0)) {
    final element? => typeProvider.iterableType(element),
    null => null,
  };
}

/// Returns the context type of the iterable of a `for`-`in` loop with
/// [parts]: `Iterable<T>`, or `Stream<T>` for `await for`, where `T` is the
/// type of the loop variable.
DartType? _iterableTypeOf(ForEachParts parts) {
  final element = switch (parts) {
    ForEachPartsWithDeclaration(
      loopVariable: DeclaredIdentifier(type: final type?),
    ) =>
      type.type,
    ForEachPartsWithIdentifier(
      identifier: SimpleIdentifier(element: VariableElement(:final type)),
    ) =>
      type,
    ForEachPartsWithPattern(:final pattern) => _patternSchemaOf(pattern),
    _ => null,
  };
  final typeProvider = _typeProviderOf(parts);
  if (element == null || typeProvider == null) {
    return null;
  }
  return parts.parent.awaitKeyword == null
      ? typeProvider.iterableType(element)
      : typeProvider.streamType(element);
}

/// Returns type argument [index] of [literal]'s type if it is determined by
/// the literal's explicit type arguments or by its context type. Otherwise
/// returns `null`: without a context, `[Style.plain]` infers `List<Style>`
/// from its element, so the element has no context type.
DartType? _elementTypeOf(TypedLiteral literal, int index) {
  if (literal.typeArguments case final arguments?) {
    return arguments.arguments.elementAtOrNull(index)?.type;
  }
  final context = _unwrapped(_contextTypeOf(literal));
  if (context is! InterfaceType) {
    return null;
  }
  final matches = switch (literal) {
    ListLiteral() => context.isDartCoreList || context.isDartCoreIterable,
    SetOrMapLiteral(isSet: true) =>
      context.isDartCoreSet || context.isDartCoreIterable,
    SetOrMapLiteral(isMap: true) => context.isDartCoreMap,
    _ => false,
  };
  return matches ? context.typeArguments.elementAtOrNull(index) : null;
}

/// Returns [type] made non-nullable, with `FutureOr` unwrapped.
DartType? _unwrapped(DartType? type) {
  var unwrapped = type == null ? null : _nonNull(type);
  while (unwrapped is InterfaceType && unwrapped.isDartAsyncFutureOr) {
    unwrapped = _nonNull(unwrapped.typeArguments.single);
  }
  return unwrapped;
}

DartType _nonNull(DartType type) => switch (type) {
  InterfaceType(nullabilitySuffix: .question) => type.element.instantiate(
    typeArguments: type.typeArguments,
    nullabilitySuffix: .none,
  ),
  _ => type,
};

DartType? _boolType(AstNode node) => _typeProviderOf(node)?.boolType;

TypeProvider? _typeProviderOf(AstNode node) => switch (node.root) {
  CompilationUnit(:final declaredFragment?) =>
    declaredFragment.element.typeProvider,
  _ => null,
};
