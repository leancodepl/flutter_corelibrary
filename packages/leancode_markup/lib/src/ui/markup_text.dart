import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:leancode_markup/leancode_markup.dart';
import 'package:leancode_markup/src/parser/markup_node.dart';
import 'package:leancode_markup/src/parser/markup_parser.dart';

class const MarkupText(
  /// The markup text to display.
  final String markup, {
  super.key,
  final List<MarkupTagStyle> tagStyles = const [],
  final Map<String, MarkupTagSpanFactory> tagFactories = const {},
  final TextStyle? style,
  final StrutStyle? strutStyle,
  final TextAlign? textAlign,
  final TextDirection? textDirection,
  final Locale? locale,
  final bool? softWrap,
  final TextOverflow? overflow,
  final TextScaler? textScaler,
  final int? maxLines,
  final String? semanticsLabel,
  final TextWidthBasis? textWidthBasis,
  final ui.TextHeightBehavior? textHeightBehavior,
  final Color? selectionColor,
}) extends StatefulWidget {
  @override
  State<MarkupText> createState() => _MarkupTextState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('markup', markup))
      ..add(IterableProperty<MarkupTagStyle>('tagStyles', tagStyles))
      ..add(
        DiagnosticsProperty<Map<String, MarkupTagSpanFactory>>(
          'tagFactories',
          tagFactories,
        ),
      )
      ..add(EnumProperty<TextAlign>('textAlign', textAlign, defaultValue: null))
      ..add(
        EnumProperty<TextDirection>(
          'textDirection',
          textDirection,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<Locale>('locale', locale, defaultValue: null))
      ..add(
        FlagProperty(
          'softWrap',
          value: softWrap,
          ifTrue: 'wrapping at box width',
          ifFalse: 'no wrapping except at line break characters',
          showName: true,
        ),
      )
      ..add(
        EnumProperty<TextOverflow>('overflow', overflow, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<TextScaler>(
          'textScaler',
          textScaler,
          defaultValue: null,
        ),
      )
      ..add(IntProperty('maxLines', maxLines, defaultValue: null))
      ..add(
        EnumProperty<TextWidthBasis>(
          'textWidthBasis',
          textWidthBasis,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<ui.TextHeightBehavior>(
          'textHeightBehavior',
          textHeightBehavior,
          defaultValue: null,
        ),
      );

    if (semanticsLabel != null) {
      properties.add(StringProperty('semanticsLabel', semanticsLabel));
    }
  }
}

class _MarkupTextState() extends State<MarkupText> {
  // The spans aren't kept, because they also depend on the theme and on tag
  // factories, which are often new closures on every build.
  late List<MarkupNode> _nodes;

  @override
  void initState() {
    super.initState();
    _nodes = _parse();
  }

  @override
  void didUpdateWidget(MarkupText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.markup != oldWidget.markup) {
      _nodes = _parse();
    }
  }

  List<MarkupNode> _parse() => parseMarkupTree(
    widget.markup,
    logger: context.getInheritedWidgetOfExactType<DefaultMarkupTheme>()?.logger,
  );

  @override
  Widget build(BuildContext context) {
    final defaultMarkupStyle = DefaultMarkupTheme.of(context);
    final spans = _spansFor(
      _nodes,
      tagStyles: [...defaultMarkupStyle.tagStyles, ...widget.tagStyles],
      tagFactories: {
        ...defaultMarkupStyle.tagFactories,
        ...widget.tagFactories,
      },
    );

    return Text.rich(
      TextSpan(children: spans),
      style: widget.style,
      strutStyle: widget.strutStyle,
      textAlign: widget.textAlign,
      textDirection: widget.textDirection,
      locale: widget.locale,
      softWrap: widget.softWrap,
      overflow: widget.overflow,
      textScaler: widget.textScaler,
      maxLines: widget.maxLines,
      semanticsLabel: widget.semanticsLabel,
      textWidthBasis: widget.textWidthBasis,
      textHeightBehavior: widget.textHeightBehavior,
      selectionColor: widget.selectionColor,
    );
  }

  /// Builds one span per node, so that a tag's style and factory apply once to
  /// everything inside the tag.
  ///
  /// [enclosingStyle] is the combined style of the tags around [nodes]. Spans
  /// inherit it on their own, except in a tag factory's child, which is
  /// a separate widget.
  List<InlineSpan> _spansFor(
    List<MarkupNode> nodes, {
    required List<MarkupTagStyle> tagStyles,
    required Map<String, MarkupTagSpanFactory> tagFactories,
    TextStyle? enclosingStyle,
  }) {
    final spans = <InlineSpan>[];

    for (final node in nodes) {
      switch (node) {
        case MarkupTextNode(:final text):
          spans.add(TextSpan(text: text));
        case MarkupTagNode(:final tag, :final children):
          final tagStyle = _styleFor(tag, tagStyles);
          final combinedStyle = enclosingStyle?.merge(tagStyle) ?? tagStyle;
          final childSpans = _spansFor(
            children,
            tagStyles: tagStyles,
            tagFactories: tagFactories,
            enclosingStyle: combinedStyle,
          );
          if (childSpans.isEmpty) {
            continue;
          }

          final tagFactory = tagFactories[tag.name];
          spans.add(
            tagFactory == null
                ? TextSpan(style: tagStyle, children: childSpans)
                : tagFactory(
                    _wrapSpan(
                      TextSpan(style: combinedStyle, children: childSpans),
                    ),
                    tag.parameter,
                  ),
          );
      }
    }

    return spans;
  }

  // TODO: tags with no styles are ignored. Do we want to react somehow?
  TextStyle? _styleFor(MarkupTag tag, List<MarkupTagStyle> tagStyles) =>
      tagStyles.where((e) => e.tagName == tag.name).fold(null, (acc, curr) {
        final style = curr.tagStyle(tag.parameter);

        return acc?.merge(style) ?? style;
      });

  /// Builds a tag factory's child, which has to get the text style on its own,
  /// because a widget inside text doesn't inherit it from that text.
  Widget _wrapSpan(InlineSpan span) {
    return Text.rich(
      TextSpan(children: [span]),
      style: widget.style,
      // The text around already scales the widgets inside it.
      textScaler: TextScaler.noScaling,
    );
  }
}
