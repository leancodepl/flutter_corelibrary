import 'package:leancode_markup/src/parser/tagged_text.dart';

/// A node of the tree that markup is parsed into.
sealed class const MarkupNode();

/// Raw text, always a leaf.
class const MarkupTextNode(final String text) extends MarkupNode;

/// A tag together with everything between its opening and closing tokens.
class const MarkupTagNode(final MarkupTag tag, final List<MarkupNode> children)
    extends MarkupNode;
