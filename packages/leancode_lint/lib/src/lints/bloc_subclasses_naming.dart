import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:leancode_lint/config.dart';
import 'package:leancode_lint/src/bloc_utils.dart';

/// Ensures that subclasses of a bloc state, event, or presentation event class
/// are prefixed with the name of the base class.
///
/// Given a BLoC named `FooBloc` with a state class `FooState` and event class
/// `FooEvent`, all their subclasses must start with the respective base name:
/// - `FooState` subclasses → `FooStateInitial`, `FooStateLoaded`, …
/// - `FooEvent` subclasses → `FooEventLoad`, `FooEventReset`, …
/// - `FooPresentationEvent` subclasses → `FooPresentationEventSuccess`, …
///
/// [BlocSubclassesNamingConfig] can also allow the `Foo` prefix alone.
class BlocSubclassesNaming({
  final BlocSubclassesNamingConfig config = const .new(),
}) extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'bloc_subclasses_naming',
    "Subclass of '{0}' should be prefixed with '{0}' (e.g. '{0}MySubclass').",
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addCompilationUnit(this, _Visitor(this, context, config));
  }
}

class _Visitor(
  final AnalysisRule rule,
  final RuleContext context,
  final BlocSubclassesNamingConfig config,
) extends SimpleAstVisitor<void> {
  @override
  void visitCompilationUnit(CompilationUnit node) {
    final classes = node.declarations.whereType<ClassDeclaration>();

    // Collect the direct state/event/presentationEvent elements of every
    // BLoC/Cubit in the compilation unit, paired with their name and, if
    // allowed as a prefix, the subject of the BLoC/Cubit. SDK types,
    // such as `Object` or `Exception`, are not bases: unrelated classes extend
    // or implement them.
    final blocRelatedBases =
        <({InterfaceElement base, String baseName, String? subject})>[];

    for (final declaration in classes) {
      final blocInfo = getBlocInfo(declaration);
      if (blocInfo == null) {
        continue;
      }

      final subject = config.allowSubjectPrefix
          ? getBlocSubject(
              declaration.namePart.typeName.lexeme,
              blocType: blocInfo.type,
            )
          : null;

      void register(TypeAnnotation? type) {
        if (type case NamedType(:final name, :final InterfaceElement element?)
            when !element.library.isInSdk) {
          blocRelatedBases.add((
            base: element,
            baseName: name.lexeme,
            subject: subject,
          ));
        }
      }

      register(blocInfo.stateType);
      register(blocInfo.eventType);
      register(blocInfo.presentationEventType);
    }

    if (blocRelatedBases.isEmpty) {
      return;
    }

    // Check that each class that descends from bloc-related bases is prefixed
    // with the name of one of them. A class descends from a base it extends,
    // implements or mixes in, at any depth, and can descend from several.
    for (final declaration in classes) {
      final element = declaration.declaredFragment?.element;
      if (element == null) {
        continue;
      }

      final ownBases = [
        for (final entry in blocRelatedBases)
          if (element != entry.base &&
              element.thisType.asInstanceOf(entry.base) != null)
            entry,
      ];
      final className = declaration.namePart.typeName;
      if (ownBases.isNotEmpty &&
          !ownBases.any(
            (entry) => [
              entry.baseName,
              ?entry.subject,
            ].any(className.lexeme.startsWith),
          )) {
        rule.reportAtToken(className, arguments: [ownBases.first.baseName]);
      }
    }
  }
}
