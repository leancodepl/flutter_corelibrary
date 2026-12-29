import 'package:equatable/equatable.dart';

// TODO: store loc spans for tokens for better error reporting

/// Token represents a single entity result from tokenizing (lexing).
/// For example a tag like `[b]` or [/b] that identify start and end of tag with a name `'b'`.
sealed class const Token() {
  String get token;
}

class const TagOpenToken(final String name, [final String? parameter])
    extends Token
    with Equatable {
  @override
  List<Object?> get props => [name, parameter];

  @override
  String get token {
    if (parameter != null) {
      return '[$name="$parameter"]';
    } else {
      return '[$name]';
    }
  }
}

class const TagCloseToken(final String name) extends Token with Equatable {
  @override
  List<Object?> get props => [name];

  @override
  String get token => '[/$name]';
}

class const TextToken(final String content) extends Token with Equatable {
  @override
  List<Object?> get props => [content];

  @override
  String get token => content;
}
