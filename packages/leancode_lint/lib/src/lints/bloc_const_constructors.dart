import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
// The SDK's own `prefer_const_constructors_in_immutables` decides whether a
// constructor can be const with `canBeConst`, which has no public equivalent.
// ignore: implementation_imports
import 'package:analyzer/src/lint/constants.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:leancode_lint/src/bloc_utils.dart';
import 'package:leancode_lint/src/utils.dart';

/// Requires state, event and presentation event classes of a Bloc or Cubit to
/// have a const unnamed constructor, unless something in the class rules it
/// out.
class BlocConstConstructors() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'bloc_const_constructors',
    'The class {0} should have a const unnamed constructor.',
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
    final element = node.declaredFragment?.element;
    if (element == null || !_blocRelatedClasses.contains(element)) {
      return;
    }

    final constructor = element.unnamedConstructor;
    if (constructor == null ||
        constructor.isConst ||
        !_canBeConst(constructor)) {
      return;
    }

    final className = node.namePart.typeName;
    final declaration = _findDeclaration(node, constructor);
    if (declaration == null) {
      rule.reportAtToken(className, arguments: [className.lexeme]);
    } else {
      final errorRange = declaration.errorRange;
      rule.reportAtOffset(
        errorRange.offset,
        errorRange.length,
        arguments: [className.lexeme],
      );
    }
  }

  bool _canBeConst(ConstructorElement constructor) {
    if (constructor.isConst) {
      return true;
    }

    final node = _blocRelatedClasses.declarations.firstWhereOrNull(
      (node) => node.declaredFragment?.element == constructor.enclosingElement,
    );
    if (node == null) {
      // Declared in another library, so it can't be changed here.
      return false;
    }

    if (constructor.redirectedConstructor case final redirectedConstructor?) {
      return _canBeConst(redirectedConstructor);
    }

    final superConstructor = constructor.superConstructor;
    return !constructor.isFactory &&
        superConstructor != null &&
        _canBeConst(superConstructor) &&
        !_hasFieldsPreventingConst(node) &&
        _isBodyAllowedInConst(node, constructor);
  }
}

/// Makes the unnamed constructor const, adding one if the class has none.
///
/// An added constructor goes in the class header if `use_primary_constructors`
/// is enabled for the file, and in the class body otherwise.
class MakeUnnamedConstructorConst({required super.context})
    extends ResolvedCorrectionProducer {
  static const kind = FixKind(
    'leancode_lint.fix.makeUnnamedConstructorConst',
    DartFixKindPriority.standard,
    'Make the unnamed constructor const',
  );

  @override
  FixKind get fixKind => kind;

  @override
  CorrectionApplicability get applicability => .automatically;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final classDeclaration = node.thisOrAncestorOfType<ClassDeclaration>();
    final constructor =
        classDeclaration?.declaredFragment?.element.unnamedConstructor;
    if (classDeclaration == null || constructor == null) {
      return;
    }

    // A const constructor can only invoke another const one, which has to be
    // fixed first.
    final invokedConstructor =
        constructor.redirectedConstructor ?? constructor.superConstructor;
    if (invokedConstructor == null || !invokedConstructor.isConst) {
      return;
    }

    final declaration = _findDeclaration(classDeclaration, constructor);
    final namePart = classDeclaration.namePart;
    final body = classDeclaration.body;
    final className = namePart.typeName;

    await builder.addDartFileEdit(file, (builder) {
      if (declaration != null) {
        builder.addSimpleInsertion(
          declaration.firstTokenAfterCommentAndMetadata.offset,
          'const ',
        );
      } else if (namePart is PrimaryConstructorDeclaration) {
        builder.addSimpleInsertion(className.offset, 'const ');
      } else if (_usesPrimaryConstructors) {
        builder
          ..addSimpleInsertion(className.offset, 'const ')
          ..addSimpleInsertion(namePart.end, '()');
      } else if (body is BlockClassBody) {
        builder.addSimpleInsertion(
          body.leftBracket.end,
          '\n  const ${className.lexeme}();\n',
        );
      }
    });
  }

  // The lint only fires with primary constructors enabled, and their syntax
  // doesn't parse without them.
  bool get _usesPrimaryConstructors =>
      isEnabled(.primary_constructors) &&
      analysisOptions.isLintEnabled('use_primary_constructors');
}

/// The declaration of [constructor] in the body of [node], or `null` if it's
/// implicit or a primary constructor.
ConstructorDeclaration? _findDeclaration(
  ClassDeclaration node,
  ConstructorElement constructor,
) => node.body.members.whereType<ConstructorDeclaration>().firstWhereOrNull(
  (declaration) => declaration.declaredFragment?.element == constructor,
);

/// Whether [node] has instance fields that a class with a const constructor
/// can't have: mutable, late, initialized with a non-constant value, or coming
/// from a mixin. Fields of superclasses are a matter of their constructors.
bool _hasFieldsPreventingConst(ClassDeclaration node) {
  final element = node.declaredFragment!.element;

  return element.fields.any(
        (field) =>
            _isDeclaredInstanceField(field) && (!field.isFinal || field.isLate),
      ) ||
      element.mixins.any(
        (mixin) => mixin.element.fields.any(_isDeclaredInstanceField),
      ) ||
      node.body.members
          .whereType<FieldDeclaration>()
          .where((declaration) => !declaration.isStatic)
          .expand((declaration) => declaration.fields.variables)
          .map((variable) => variable.initializer)
          .nonNulls
          .any(
            (initializer) => initializer.computeConstantValue()?.value == null,
          );
}

bool _isDeclaredInstanceField(FieldElement field) =>
    !field.isStatic &&
    (field.isOriginDeclaration || field.isOriginDeclaringFormalParameter);

/// Whether the body and initializers of [constructor], if any, are allowed in
/// a const constructor.
bool _isBodyAllowedInConst(
  ClassDeclaration node,
  ConstructorElement constructor,
) {
  if (_findDeclaration(node, constructor) case final declaration?) {
    return declaration.body is EmptyFunctionBody && declaration.canBeConst;
  }

  if (node.namePart case final PrimaryConstructorDeclaration declaration) {
    final body = node.body.members
        .whereType<PrimaryConstructorBody>()
        .firstOrNull;
    return (body == null || body.body is EmptyFunctionBody) &&
        declaration.canBeConst;
  }

  return true;
}
