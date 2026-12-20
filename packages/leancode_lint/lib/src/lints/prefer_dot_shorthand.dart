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
import 'package:analyzer/dart/element/type_system.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:leancode_lint/config.dart';
import 'package:leancode_lint/src/context_type.dart';

/// Reports a static member, an enum value, or a constructor that is written
/// with its type name even though the context type is the same type, so a
/// dot shorthand could be used instead. For example, `Alignment.center`
/// passed to a parameter of type `Alignment` is reported, and `.center` is
/// suggested.
///
/// The context type comes from [contextTypeOf]; a nullable type and
/// `FutureOr<T>` resolve to the underlying type. Explicit type arguments are
/// only removed when they are the same as the context type's. Nothing inside
/// annotations is reported, because some tools parse annotations themselves
/// and do not support dot shorthands (`package:test` reads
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
