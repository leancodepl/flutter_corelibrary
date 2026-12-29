import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Raw text together with applied active tags.
class TaggedText(final String text, {final List<MarkupTag> tags = const []})
    with Equatable {
  @override
  String toString() => 'TaggedText($text, $tags)';

  @override
  List<Object?> get props => [text, tags];
}

/// A markup tag which decorates some piece of text.
@immutable
class const MarkupTag(final String name, [final String? parameter])
    with Equatable {
  @override
  String toString() =>
      'MarkupTag($name${parameter != null ? ', $parameter' : ''})';

  @override
  List<Object?> get props => [name, parameter];
}
