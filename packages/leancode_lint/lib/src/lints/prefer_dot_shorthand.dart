import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/type_provider.dart';
import 'package:analyzer/dart/element/type_system.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:leancode_lint/config.dart';

/// Reports a static member, an enum value, or a constructor that is written
/// with its type name even though the context type is the same type, so a
/// dot shorthand could be used instead. For example, `Alignment.center`
/// passed to a parameter of type `Alignment` is reported, and `.center` is
/// suggested.
///
/// The analyzer does not store context types, so the rule determines them
/// from the parent of the expression:
///
/// - an argument of an invocation, `super(...)`, `this(...)`, or an enum
///   value, and an index (`map[Key.a]`), using the parameter's type, and the
///   argument of an extension override, using the extended type. If the
///   parameter's type contains type parameters, they must be determined by
///   something other than the argument itself: by explicit type arguments,
///   by the receiver for an instance member (`styles.add(.center)` on a
///   `List<Alignment>`), or by the context type of the invocation.
/// - a variable initializer (including an overriding field without a type,
///   which gets the overridden member's type), a field initializer in a
///   constructor, a default value, and the right-hand side of an assignment,
///   a compound assignment (`+=`), or a pattern declaration or assignment
/// - a `return` statement or `=>` body, using the declared return type, or
///   for a function literal, the return type of its context type. In an
///   `async` body, the context type is `FutureOr<T>` for a declared
///   `Future<T>` or `FutureOr<T>`, which a record or function literal does not
///   see through.
///   `yield` and `yield*` use the element type of `Iterable<T>` or
///   `Stream<T>`.
/// - the right operand of an operator, using the operator's parameter type,
///   or for `==` and `!=`, the type of the left operand
/// - both operands of `??`. Without a context type, the right operand uses
///   the type of the left operand, where the language does the same.
/// - a condition (`if`, `while`, `do`, `for`, `assert`, `?:`, `when`, and
///   collection `if`), and the operands of `!`, `&&` and `||`, which are
///   `bool`
/// - a constant pattern and a relational pattern
/// - a branch of `?:` or a switch expression, a parenthesized expression,
///   an `await` operand, and the target of a cascade
/// - a field of a record literal with a record context type
/// - an element of a list, set, or map literal with explicit type arguments
///   or a context type, including inside `if`, `for`, `?`, and spreads, and
///   the iterable of a `for`-`in` or `await for` loop with a typed loop
///   variable
/// - the start of a selector chain (`Duration.zero.abs()`), using the
///   context type of the whole chain
///
/// A nullable context type and `FutureOr<T>` are resolved to the underlying
/// type. Explicit type arguments are only removed when they are the same as
/// the context type's, and never at the start of a selector chain, which is
/// inferred without the context type. Nothing inside annotations is
/// reported, because some tools parse annotations themselves and do not
/// support dot shorthands (`package:test` evaluates
/// `@Timeout(Duration(minutes: 1))` this way).
///
/// The kinds of members that are reported are configured via
/// `LeanCodeLintConfig.preferDotShorthand`.
class PreferDotShorthand({required final PreferDotShorthandConfig config})
    extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'prefer_dot_shorthand',
    "The context type is already '{0}'; a dot shorthand can leave it out.",
    correctionMessage: "Try replacing '{0}.{1}' with '.{1}'.",
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this, config, context.typeSystem);
    registry
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor)
      ..addMethodInvocation(this, visitor)
      ..addInstanceCreationExpression(this, visitor);
  }
}

class _Visitor(
  final AnalysisRule rule,
  final PreferDotShorthandConfig config,
  final TypeSystem typeSystem,
) extends SimpleAstVisitor<void> {
  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) => _check(node);

  @override
  void visitPropertyAccess(PropertyAccess node) => _check(node);

  @override
  void visitMethodInvocation(MethodInvocation node) => _check(node);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      _check(node);

  void _check(Expression node) {
    final qualified = qualifiedMemberOf(node);
    if (qualified == null ||
        !_reports(qualified.kind) ||
        node.thisOrAncestorOfType<Annotation>() != null) {
      return;
    }
    // A shorthand at the start of a selector chain, such as `.zero` in
    // `.zero.abs()`, is looked up in the context type of the whole chain.
    final chain = _selectorChainOf(node);
    if (chain != node && qualified.parameterized != null) {
      // The start of a chain is inferred without the context type, so its
      // type arguments can't be left out.
      return;
    }
    final context = contextTypeOf(chain);
    if (context == null) {
      return;
    }
    final shorthandType = shorthandTypeOf(context, typeSystem);
    if (shorthandType == null || shorthandType.element != qualified.type) {
      return;
    }
    // Explicit type arguments can only be removed when they are the same as
    // the context type's.
    if (qualified.parameterized case final written?
        when written != shorthandType) {
      return;
    }
    rule.reportAtNode(node, arguments: [qualified.typeName, qualified.member]);
  }

  bool _reports(MemberKind kind) => switch (kind) {
    .unnamedConstructor => config.unnamedConstructors,
    .namedConstructor => config.namedConstructors,
    .staticMember => config.staticMembers,
    .enumValue => config.enumValues,
  };
}

/// The kinds of members that can be written as a dot shorthand.
enum MemberKind() {
  unnamedConstructor,
  namedConstructor,
  staticMember,
  enumValue,
}

/// A member accessed through its type name, such as `Alignment.center`,
/// `int.parse(s)` or `Key(path, c)`. [typeRange] is the range of the type
/// name, which the fix replaces with [replacement]. [parameterized] is the
/// written type when it has explicit type arguments, for example `List<int>`
/// in `List<int>.filled(1, 0)`, or is a type alias, which can fix them.
class const QualifiedMember({
  required final MemberKind kind,
  required final InterfaceElement type,
  required final String typeName,
  required final String member,
  required final SourceRange typeRange,
  required final String replacement,
  required final InterfaceType? parameterized,
});

/// Returns [node] as a [QualifiedMember], or `null` if it is not a static
/// member access, an enum value, a static method call, or a constructor call
/// written with its type name, or with a type alias of it.
QualifiedMember? qualifiedMemberOf(Expression node) {
  switch (node) {
    case PrefixedIdentifier(
          prefix: final Identifier typeNode,
          identifier: final member,
        ) ||
        PropertyAccess(
          target: final Identifier typeNode,
          propertyName: final member,
        ) ||
        MethodInvocation(
          target: final Identifier typeNode,
          methodName: final member,
        ):
      final type = _interfaceNamedBy(typeNode.element);
      if (type == null) {
        return null;
      }
      return .new(
        kind: _isEnumValue(member.element) ? .enumValue : .staticMember,
        type: type,
        typeName: typeNode.toSource(),
        member: member.name,
        typeRange: range.node(typeNode),
        replacement: '',
        parameterized: null,
      );
    case InstanceCreationExpression(
      constructorName: ConstructorName(type: final namedType, :final name),
    ):
      final type = _interfaceNamedBy(namedType.element);
      if (type == null) {
        return null;
      }
      return .new(
        kind: name == null || name.name == 'new'
            ? .unnamedConstructor
            : .namedConstructor,
        type: type,
        typeName: namedType.toSource(),
        member: name?.name ?? 'new',
        typeRange: range.node(namedType),
        replacement: name == null ? '.new' : '',
        // A type alias can fix type arguments, like written ones.
        parameterized:
            namedType.typeArguments != null ||
                namedType.element is TypeAliasElement
            ? switch (namedType.type) {
                final InterfaceType type => type,
                _ => null,
              }
            : null,
      );
    default:
      return null;
  }
}

/// Returns the class, enum, mixin, or extension type that [element] names,
/// directly or through a type alias.
InterfaceElement? _interfaceNamedBy(Element? element) => switch (element) {
  final InterfaceElement interface => interface,
  TypeAliasElement(aliasedType: InterfaceType(:final element)) => element,
  _ => null,
};

bool _isEnumValue(Element? element) => switch (element) {
  GetterElement(variable: FieldElement(isEnumConstant: true)) => true,
  _ => false,
};

/// Returns the type that a dot shorthand in a context of type [type]
/// resolves against: the type made non-nullable, with `FutureOr` unwrapped.
/// Returns `null` if the result is not an interface type.
InterfaceType? shorthandTypeOf(DartType type, TypeSystem typeSystem) {
  var shorthandType = typeSystem.promoteToNonNull(type);
  while (shorthandType.isDartAsyncFutureOr) {
    shorthandType = typeSystem.promoteToNonNull(
      (shorthandType as InterfaceType).typeArguments.single,
    );
  }
  return switch (shorthandType) {
    final InterfaceType interface => interface,
    _ => null,
  };
}

/// Returns the outermost expression of the selector chain that starts with
/// [node], such as `Duration.zero.abs()` for `Duration.zero`, or [node] if it
/// does not start one. A shorthand at the start of a chain is looked up in
/// the context type of the whole chain.
Expression _selectorChainOf(Expression node) {
  final parent = node.parent;
  final isTarget = switch (parent) {
    PropertyAccess(:final target) ||
    MethodInvocation(:final target) ||
    IndexExpression(:final target) => target == node,
    FunctionExpressionInvocation(:final function) => function == node,
    PostfixExpression(:final operand, operator: Token(type: .BANG)) =>
      operand == node,
    _ => false,
  };
  return isTarget ? _selectorChainOf(parent! as Expression) : node;
}

/// Returns the context type of [node], or `null` if it has none or the rule
/// cannot determine it. The analyzer does not store context types, so this
/// walks up the parents of [node]. Arguments of annotations get `null` on
/// purpose: some tools parse annotations themselves and do not support dot
/// shorthands.
DartType? contextTypeOf(Expression node) {
  final parent = node.parent;
  return switch (parent) {
    // Arguments of invocations, `super(...)`, `this(...)`, and enum values.
    ArgumentList(parent: Annotation()) => null,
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
        when argumentExpression == node && invocation is! Annotation =>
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
    FormalParameterDefaultClause(
      :final value,
      parent: final FormalParameter parameter,
    )
        when value == node =>
      parameter.declaredFragment?.element.type,
    PatternVariableDeclaration(:final expression, :final pattern) ||
    PatternAssignment(
      :final expression,
      :final pattern,
    ) when expression == node => _patternSchemaOf(pattern),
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
    ReturnStatement(:final expression) when expression == node =>
      _returnedTypeOf(parent.thisOrAncestorOfType<FunctionBody>()),
    ExpressionFunctionBody(:final expression) when expression == node =>
      _returnedTypeOf(parent),
    YieldStatement(:final expression, :final star) when expression == node =>
      switch (_generatorTypeOf(parent.thisOrAncestorOfType<FunctionBody>())) {
        final generator? when star == null => generator.typeArguments.single,
        final generator => generator,
      },

    // Operators.
    BinaryExpression(
      :final leftOperand,
      :final rightOperand,
      operator: Token(type: .EQ_EQ || .BANG_EQ),
    )
        when rightOperand == node =>
      leftOperand.staticType,
    // Without a context type, the right operand of `??` gets the type of the
    // left one, but `contextTypeOf` also returns `null` for a context type it
    // cannot determine, so this is only done where there is surely none.
    BinaryExpression(
      :final leftOperand,
      :final rightOperand,
      operator: Token(type: .QUESTION_QUESTION),
    ) =>
      contextTypeOf(parent) ??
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
    RelationalPattern(:final operand, operator: Token(type: .EQ_EQ || .BANG_EQ))
        when operand == node =>
      parent.matchedValueType,
    RelationalPattern(:final operand, :final element?) when operand == node =>
      element.formalParameters.firstOrNull?.type,

    // Expressions that pass their own context type on.
    final ParenthesizedExpression wrapper => contextTypeOf(wrapper),
    // `await e` in a context of type `K` gives `e` the context `FutureOr<K>`.
    final AwaitExpression await_ => switch (contextTypeOf(await_)) {
      final context? => _typeProviderOf(node)?.futureOrType(context),
      null => null,
    },
    CascadeExpression(:final target) when target == node => contextTypeOf(
      parent,
    ),
    ConditionalExpression(:final thenExpression, :final elseExpression)
        when thenExpression == node || elseExpression == node =>
      contextTypeOf(parent),
    SwitchExpressionCase(
      :final expression,
      parent: final SwitchExpression switch_,
    )
        when expression == node =>
      contextTypeOf(switch_),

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
  final context = contextTypeOf(invocation);
  final staticType = invocation.staticType;
  if (returnType == null || context == null || staticType == null) {
    return null;
  }
  final fromContext = _matchTypeParameters(returnType, context);
  final fromType = _matchTypeParameters(returnType, staticType);
  // The context can give `FutureOr<X>` or `X?` where inference ends at `X`,
  // which makes no difference to a shorthand.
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
  final overrides = owner.allSupertypes.any(
    (supertype) =>
        supertype.getGetter(name) != null || supertype.getSetter(name) != null,
  );
  return overrides ? field.type : null;
}

/// Returns the declared return type of the function with [body]. For a
/// function literal, this is the return type of its context type, and for a
/// method without a return type, the type of the method it overrides.
/// Returns `null` for a local function without a return type, whose return
/// type is inferred.
DartType? _declaredReturnType(FunctionBody body) => switch (body.parent) {
  MethodDeclaration(:final returnType?) => returnType.type,
  MethodDeclaration(:final declaredFragment?) =>
    declaredFragment.element.returnType,
  FunctionExpression(parent: FunctionDeclaration(:final returnType)) =>
    returnType?.type,
  // Unlike a collection literal, a function literal gets no context from
  // `FutureOr<F>`.
  final FunctionExpression function => switch (contextTypeOf(function)) {
    FunctionType(:final returnType) => returnType,
    _ => null,
  },
  _ => null,
};

/// Returns the context type of a `return` in [body]: the declared return
/// type, or in an `async` body, `FutureOr<T>` for a declared `Future<T>` or
/// `FutureOr<T>`. Returns `null` for a generator.
DartType? _returnedTypeOf(FunctionBody? body) {
  if (body == null || body.isGenerator) {
    return null;
  }
  final declared = _declaredReturnType(body);
  if (declared == null) {
    return null;
  }
  if (!body.isAsynchronous) {
    return declared;
  }
  return switch (_futureArgument(declared)) {
    final value? => _typeProviderOf(body)?.futureOrType(value),
    null => null,
  };
}

/// Returns the declared `Iterable<T>` of a `sync*` [body], or `Stream<T>` of
/// an `async*` one. Otherwise returns `null`.
InterfaceType? _generatorTypeOf(FunctionBody? body) {
  if (body == null || !body.isGenerator) {
    return null;
  }
  return switch (_declaredReturnType(body)) {
    final InterfaceType type
        when body.isSynchronous
            ? type.isDartCoreIterable
            : type.isDartAsyncStream =>
      type,
    _ => null,
  };
}

/// Returns `T` if [type] is `Future<T>` or `FutureOr<T>`, which is the type
/// an `async` body returns. Otherwise returns `null`.
DartType? _futureArgument(DartType type) => switch (type) {
  InterfaceType(:final typeArguments)
      when type.isDartAsyncFuture || type.isDartAsyncFutureOr =>
    typeArguments.single,
  _ => null,
};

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
  final context = switch (contextTypeOf(record)) {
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
/// against in a pattern declaration or assignment, or `null` if it gives
/// none or the rule cannot determine it.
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
/// from its element, which would not be possible with a shorthand.
DartType? _elementTypeOf(TypedLiteral literal, int index) {
  if (literal.typeArguments case final arguments?) {
    return arguments.arguments.elementAtOrNull(index)?.type;
  }
  final context = _unwrapped(contextTypeOf(literal));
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

/// Replaces the reported expression with a dot shorthand.
class ReplaceWithDotShorthand({required super.context})
    extends ResolvedCorrectionProducer {
  static const kind = FixKind(
    'leancode_lint.fix.replaceWithDotShorthand',
    DartFixKindPriority.standard,
    'Replace with a dot shorthand',
  );

  @override
  CorrectionApplicability get applicability => .automatically;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final qualified = qualifiedMemberOf(node as Expression)!;
    await builder.addDartFileEdit(
      file,
      (builder) => builder.addSimpleReplacement(
        qualified.typeRange,
        qualified.replacement,
      ),
    );
  }
}
