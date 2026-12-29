import 'package:leancode_markup/leancode_markup.dart';
import 'package:leancode_markup/src/parser/lexer.dart';
import 'package:leancode_markup/src/parser/markup_node.dart';
import 'package:leancode_markup/src/parser/tokens.dart';
import 'package:logging/logging.dart';
import 'package:meta/meta.dart';

Iterable<TaggedText> parseMarkup(String markup, {Logger? logger}) {
  final tokens = lexer.parse(markup).value;
  final cleanTokens = cleanUpTokens(tokens, markup, logger: logger);

  return parseTokens(cleanTokens, markup);
}

/// Like [parseMarkup], but keeps the nesting of tags.
@internal
List<MarkupNode> parseMarkupTree(String markup, {Logger? logger}) {
  final tokens = lexer.parse(markup).value;
  final cleanTokens = cleanUpTokens(tokens, markup, logger: logger);

  return parseTokenTree(cleanTokens, markup);
}

/// Transform [tokens] into a balanced list of open and close tokens.
/// Shows invalid tokens as text.
@internal
Tokens cleanUpTokens(Tokens tokens, String source, {Logger? logger}) {
  final openingTokens = <(TagOpenToken, int)>[];
  final balanced = tokens.toList();

  // Iterate through tags to verify if all have matching pair
  for (final (index, token) in tokens.indexed) {
    switch (token) {
      case TagOpenToken():
        openingTokens.add((token, index));
      case TagCloseToken(:final name):
        if (openingTokens.isEmpty) {
          balanced[index] = TextToken(token.token);
        } else if (openingTokens.last.$1.name != name) {
          final lastIndex = openingTokens.lastIndexWhere(
            (openingToken) => openingToken.$1.name == name,
          );

          if (lastIndex == -1) {
            // If there's no matching opening token, change closing token to TextToken
            balanced[index] = TextToken(token.token);
          } else {
            // If there's matching opening token, change tokens that are after it,
            // on list to TextTokens
            openingTokens.sublist(lastIndex + 1).forEach((element) {
              balanced[element.$2] = TextToken(element.$1.token);
            });

            // Remove from openingTokens invalid tokens and one valid token,
            // matching to closing token
            openingTokens.removeRange(lastIndex, openingTokens.length);
          }
        } else {
          openingTokens.removeLast();
        }
      case TextToken():
    }
  }

  /// Change remaining opening tokens to TextToken
  for (final element in openingTokens) {
    balanced[element.$2] = TextToken(element.$1.token);
  }

  return balanced;
}

/// Parses tokens into tagged texts.
/// Assumes [tokens] were constructed from [source] with [lexer].
@internal
Iterable<TaggedText> parseTokens(Tokens tokens, String source) =>
    _flatten(parseTokenTree(tokens, source), const []);

Iterable<TaggedText> _flatten(
  List<MarkupNode> nodes,
  List<MarkupTag> tags,
) sync* {
  for (final node in nodes) {
    switch (node) {
      case MarkupTextNode(:final text):
        yield TaggedText(text, tags: tags);
      case MarkupTagNode(:final tag, :final children):
        yield* _flatten(children, [...tags, tag]);
    }
  }
}

/// Parses tokens into a tree of tags and texts.
/// Assumes [tokens] were constructed from [source] with [lexer].
@internal
List<MarkupNode> parseTokenTree(Tokens tokens, String source) {
  final root = <MarkupNode>[];
  // Tags that are still open, each with the children collected so far.
  final openTags = <(MarkupTag, List<MarkupNode>)>[];

  for (final token in tokens) {
    final siblings = openTags.isEmpty ? root : openTags.last.$2;

    switch (token) {
      case TagOpenToken(:final name, :final parameter):
        final tag = MarkupTag(name, parameter);
        final children = <MarkupNode>[];
        siblings.add(MarkupTagNode(tag, children));
        openTags.add((tag, children));
      case TagCloseToken(:final name):
        if (openTags.isEmpty || openTags.last.$1.name != name) {
          throw MarkupParsingException(
            'Found a closing tag without a matching opening one.',
            source,
          );
        }
        openTags.removeLast();
      case TextToken(:final content):
        siblings.add(MarkupTextNode(content));
    }
  }

  if (openTags.isNotEmpty) {
    throw MarkupParsingException(
      'Not all opening tags have a matching closing one.',
      source,
    );
  }

  return root;
}

class const MarkupParsingException(super.message, super.source)
    extends FormatException {
  @override
  String toString() {
    return 'MarkupParsingException: ${super.toString()}';
  }
}
