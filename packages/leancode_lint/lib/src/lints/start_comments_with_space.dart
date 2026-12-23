import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// Forces comments/docs to start with a space.
class StartCommentsWithSpace() extends AnalysisRule {
  this : super(name: code.lowerCaseName, description: code.problemMessage);

  static const code = LintCode(
    'start_comments_with_space',
    'Start {0} with a space.',
    severity: .WARNING,
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry
      ..addCompilationUnit(
        this,
        _RegularCommentVisitor((token) => _visitCommentToken(token, .comment)),
      )
      ..addComment(this, _Visitor(this, context));
  }

  void _visitCommentToken(Token token, _CommentType type) {
    if (_commentErrorOffset(token) case final contentStart?) {
      reportAtOffset(
        token.offset + contentStart,
        0,
        arguments: [type.pluralName],
      );
    }
  }
}

/// Calls [listener] with every `//` comment, but not `///` doc comments.
class _RegularCommentVisitor(final void Function(Token comment) listener)
    extends SimpleAstVisitor<void> {
  @override
  void visitCompilationUnit(CompilationUnit node) {
    bool isRegularComment(Token commentToken) {
      final token = commentToken.toString();

      return !token.startsWith('///') && token.startsWith('//');
    }

    Token? token = node.root.beginToken;
    while (token != null) {
      Token? commentToken = token.precedingComments;
      while (commentToken != null) {
        if (isRegularComment(commentToken)) {
          listener(commentToken);
        }
        commentToken = commentToken.next;
      }

      if (token == token.next) {
        break;
      }

      token = token.next;
    }
  }
}

class _Visitor(final StartCommentsWithSpace rule, final RuleContext context)
    extends SimpleAstVisitor<void> {
  @override
  void visitComment(Comment node) {
    for (final token in node.tokens) {
      rule._visitCommentToken(token, .doc);
    }
  }
}

int? _commentErrorOffset(Token comment) {
  final lexeme = comment.lexeme;

  // find index of first char after `/`
  var contentStart = 0;
  while (lexeme.length > contentStart && lexeme[contentStart] == '/') {
    contentStart += 1;
  }

  final needsSpace =
      lexeme.length != contentStart && lexeme[contentStart] != ' ';

  if (needsSpace) {
    return contentStart;
  }
  return null;
}

enum _CommentType(final String pluralName) {
  comment('comments'),
  doc('doc comments'),
}

class AddStartingSpaceToComment({required super.context})
    extends ResolvedCorrectionProducer {
  @override
  FixKind get fixKind => const .new(
    'leancode_lint.fix.addStartingSpaceToComment',
    DartFixKindPriority.standard,
    'Add leading space to comment',
  );

  @override
  CorrectionApplicability get applicability => .automatically;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    await builder.addDartFileEdit(
      file,
      (builder) => builder.addSimpleInsertion(diagnosticOffset!, ' '),
    );
  }
}
