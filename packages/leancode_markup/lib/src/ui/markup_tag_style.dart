import 'package:flutter/painting.dart';

typedef TagStyleCreator = TextStyle Function(String? parameter);

abstract class const MarkupTagStyle(final String tagName) {
  factory delegate({
    required String tagName,
    required TagStyleCreator styleCreator,
  }) => _MarkupTagStyle(tagName, styleCreator);

  TextStyle tagStyle(String? parameter);
}

class const _MarkupTagStyle(super.tagName, final TagStyleCreator styleCreator)
    extends MarkupTagStyle {
  @override
  TextStyle tagStyle(String? parameter) => styleCreator(parameter);
}
