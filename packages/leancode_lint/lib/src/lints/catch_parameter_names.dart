import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:leancode_lint/config.dart';

/// Enforces consistent names for `catch` clause parameters.
///
/// By default:
/// - exception parameter → `err`
/// - stack trace parameter → `st`
///
/// These names can be customized via `LeanCodeLintConfig.catchParameterNames`.
///
/// Untyped `catch` clauses check both parameters, while typed `on T catch`
/// clauses only enforce the stack trace name.
class CatchParameterNames({required final CatchParameterNamesConfig config})
    extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'catch_parameter_names',
    'Parameter name for the {0} is non-standard.',
    correctionMessage: 'Rename the parameter to `{1}`.',
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addCatchClause(this, _Visitor(this, context, config));
  }
}

class _Visitor(
  final AnalysisRule rule,
  final RuleContext context,
  final CatchParameterNamesConfig config,
) extends SimpleAstVisitor<void> {
  @override
  void visitCatchClause(CatchClause node) {
    for (final (parameter, kind) in _checkedParameters(node)) {
      final actualName = parameter.name.lexeme;
      final preferred = kind.preferredName(config);

      if (actualName != '_' && actualName != preferred) {
        rule.reportAtNode(parameter, arguments: [kind.name, preferred]);
      }
    }
  }
}

/// The parameters of [node] whose names the rule enforces.
Iterable<(CatchClauseParameter, _CatchClauseParameter)> _checkedParameters(
  CatchClause node,
) => [
  // not a typed catch `} on TypeName {`
  if (node.exceptionType == null)
    if (node.exceptionParameter case final parameter?) (parameter, .exception),
  if (node.stackTraceParameter case final parameter?) (parameter, .stackTrace),
];

/// Renames a `catch` clause parameter and its usages to the name preferred by
/// [config].
///
/// Not offered when the preferred name already means something else in the
/// `catch` clause, because the rename could then break the code or change what
/// it does.
class RenameCatchParameter({
  required super.context,
  required final CatchParameterNamesConfig config,
}) extends ResolvedCorrectionProducer {
  static const kind = FixKind(
    'leancode_lint.fix.renameCatchParameter',
    DartFixKindPriority.standard,
    "Rename to '{0}'",
  );

  String? _newName;

  @override
  FixKind get fixKind => kind;

  @override
  List<String>? get fixArguments => [?_newName];

  @override
  CorrectionApplicability get applicability => .automatically;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final parameter = node.thisOrAncestorOfType<CatchClauseParameter>();
    final catchClause = parameter?.parent;
    final element = parameter?.declaredFragment?.element;
    if (parameter == null || catchClause is! CatchClause || element == null) {
      return;
    }

    final newName = _preferredName(catchClause, parameter);
    if (newName == null) {
      return;
    }

    final usages = _UsageFinder(element);
    catchClause.body.accept(usages);
    if (_isNameTaken(catchClause, newName, usages.argumentNames) ||
        usages.identifiers.any(
          (usage) => _isInCatchRenamedTo(newName, usage, catchClause),
        )) {
      return;
    }

    _newName = newName;
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(range.token(parameter.name), newName);
      for (final usage in usages.identifiers) {
        builder.addSimpleReplacement(range.node(usage), newName);
      }
    });
  }

  String? _preferredName(CatchClause clause, CatchClauseParameter parameter) {
    for (final (checked, kind) in _checkedParameters(clause)) {
      if (checked == parameter) {
        return kind.preferredName(config);
      }
    }
    return null;
  }

  /// Whether [name] appears in [clause] other than as a member of an explicit
  /// target (`failure.err`) or as the name of an argument (`log(err: e)`).
  bool _isNameTaken(CatchClause clause, String name, Set<Token> argumentNames) {
    for (
      Token? token = clause.beginToken;
      token != null && token.offset < clause.end;
      token = token.next
    ) {
      final isMember = const {
        '.',
        '?.',
        '..',
        '?..',
      }.contains(token.previous?.lexeme);
      if (token.lexeme == name && !isMember && !argumentNames.contains(token)) {
        return true;
      }
    }
    return false;
  }

  /// Whether [usage] is in a `catch` clause nested in [outer] that has its own
  /// parameter to rename to [name]. With both fixes applied at once, such as by
  /// `dart fix`, that parameter would shadow the outer one.
  bool _isInCatchRenamedTo(String name, AstNode usage, CatchClause outer) {
    for (
      var clause = usage.thisOrAncestorOfType<CatchClause>();
      clause != null && clause != outer;
      clause = clause.parent?.thisOrAncestorOfType<CatchClause>()
    ) {
      for (final (parameter, kind) in _checkedParameters(clause)) {
        if (parameter.name.lexeme != '_' &&
            kind.preferredName(config) == name) {
          return true;
        }
      }
    }
    return false;
  }
}

class _UsageFinder(final Element element) extends RecursiveAstVisitor<void> {
  final identifiers = <SimpleIdentifier>[];
  final argumentNames = <Token>{};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element == element) {
      identifiers.add(node);
    }
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    argumentNames.add(node.name);
    super.visitNamedArgument(node);
  }
}

enum _CatchClauseParameter() {
  exception,
  stackTrace;

  String preferredName(CatchParameterNamesConfig config) => switch (this) {
    exception => config.exception,
    stackTrace => config.stackTrace,
  };
}
