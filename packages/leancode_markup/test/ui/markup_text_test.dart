import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leancode_markup/leancode_markup.dart';

void main() {
  const bold = TextStyle(fontWeight: FontWeight.bold);
  const italic = TextStyle(fontStyle: FontStyle.italic);

  Future<void> pumpMarkup(
    WidgetTester tester,
    String markup, {
    Map<String, MarkupTagSpanFactory> tagFactories = const {},
  }) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MarkupText(
        markup,
        tagStyles: DefaultMarkupTheme.basicTags,
        tagFactories: tagFactories,
      ),
    ),
  );

  /// The spans built from the markup, without the ones `Text.rich` adds.
  List<InlineSpan>? markupSpans(WidgetTester tester) {
    final text = tester.widget<Text>(find.byType(Text));

    return (text.textSpan! as TextSpan).children;
  }

  testWidgets('nests spans like the tags in the markup', (tester) async {
    await pumpMarkup(tester, '[b]aaa [i]bbb[/i][/b] ccc');

    expect(markupSpans(tester), const [
      TextSpan(
        style: bold,
        children: [
          TextSpan(text: 'aaa '),
          TextSpan(
            style: italic,
            children: [TextSpan(text: 'bbb')],
          ),
        ],
      ),
      TextSpan(text: ' ccc'),
    ]);
  });

  testWidgets('keeps neighboring tags with the same name separate', (
    tester,
  ) async {
    await pumpMarkup(tester, '[b]a[/b][b]b[/b]');

    expect(markupSpans(tester), const [
      TextSpan(
        style: bold,
        children: [TextSpan(text: 'a')],
      ),
      TextSpan(
        style: bold,
        children: [TextSpan(text: 'b')],
      ),
    ]);
  });

  testWidgets('shows new markup after a rebuild', (tester) async {
    await pumpMarkup(tester, '[b]a[/b]');
    await pumpMarkup(tester, '[i]b[/i]');

    expect(markupSpans(tester), const [
      TextSpan(
        style: italic,
        children: [TextSpan(text: 'b')],
      ),
    ]);
  });

  testWidgets('uses new tag styles and factories with the same markup', (
    tester,
  ) async {
    const markup = '[x]a[/x][y]b[/y]';

    Future<void> pump(TextStyle style, String text) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultMarkupTheme(
          tagStyles: [
            MarkupTagStyle.delegate(tagName: 'x', styleCreator: (_) => style),
          ],
          child: MarkupText(
            markup,
            tagFactories: {'y': (_, _) => TextSpan(text: text)},
          ),
        ),
      ),
    );

    await pump(bold, 'old');
    await pump(italic, 'new');

    expect(markupSpans(tester), const [
      TextSpan(
        style: italic,
        children: [TextSpan(text: 'a')],
      ),
      TextSpan(text: 'new'),
    ]);
  });

  group('tag factory', () {
    late List<(Widget, String?)> calls;

    setUp(() => calls = []);

    InlineSpan factory(Widget child, String? parameter) {
      calls.add((child, parameter));
      return WidgetSpan(child: child);
    }

    testWidgets('is called once for a tag with other tags inside', (
      tester,
    ) async {
      await pumpMarkup(
        tester,
        '[url="https://leancode.co"]aaa [b]bbb[/b] ccc[/url]',
        tagFactories: {'url': factory},
      );

      final (child, parameter) = calls.single;
      expect(parameter, 'https://leancode.co');
      expect((child as Text).textSpan!.toPlainText(), 'aaa bbb ccc');
    });

    testWidgets('gets a child styled by the tags around it', (tester) async {
      await pumpMarkup(
        tester,
        '[b][i][url]aaa[/url][/i][/b]',
        tagFactories: {'url': factory},
      );

      final (child, _) = calls.single;
      expect(
        (child as Text).textSpan,
        TextSpan(
          children: [
            TextSpan(
              style: bold.merge(italic),
              children: const [TextSpan(text: 'aaa')],
            ),
          ],
        ),
      );
    });

    testWidgets('wraps the factories of the tags inside', (tester) async {
      await pumpMarkup(
        tester,
        '[url="outer"]a[sup="inner"]b[/sup][/url]',
        tagFactories: {'url': factory, 'sup': factory},
      );

      expect(calls.map((call) => call.$2), ['inner', 'outer']);
      expect(
        find.descendant(
          of: find.byWidget(calls.last.$1),
          matching: find.byWidget(calls.first.$1),
        ),
        findsOneWidget,
      );
    });

    group('gives its child the same look as the text around it', () {
      const style = TextStyle(fontSize: 30, color: Color(0xFFFF0000));

      /// Pumps [markup] and returns the style and the size of its text.
      Future<(TextStyle, Size)> pumpAndMeasure(
        WidgetTester tester,
        String markup, {
        TextStyle? style,
        TextStyle defaultStyle = const TextStyle(),
        TextScaler textScaler = TextScaler.noScaling,
      }) async {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(textScaler: textScaler),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: DefaultTextStyle(
                style: defaultStyle,
                child: Center(
                  child: MarkupText(
                    markup,
                    style: style,
                    tagFactories: {'url': factory},
                  ),
                ),
              ),
            ),
          ),
        );

        final innermost = tester.widget<RichText>(find.byType(RichText).last);
        return (innermost.text.style!, tester.getSize(find.byType(MarkupText)));
      }

      testWidgets('with a style from MarkupText', (tester) async {
        final plain = await pumpAndMeasure(tester, 'aaa', style: style);
        final tagged = await pumpAndMeasure(
          tester,
          '[url]aaa[/url]',
          style: style,
        );

        expect(tagged, plain);
        expect(tagged.$1.color, style.color);
      });

      testWidgets('with a style from DefaultTextStyle', (tester) async {
        final plain = await pumpAndMeasure(tester, 'aaa', defaultStyle: style);
        final tagged = await pumpAndMeasure(
          tester,
          '[url]aaa[/url]',
          defaultStyle: style,
        );

        expect(tagged, plain);
        expect(tagged.$1.color, style.color);
      });

      testWidgets('with scaled text and nested factories', (tester) async {
        const textScaler = TextScaler.linear(2);
        final plain = await pumpAndMeasure(
          tester,
          'aaa',
          style: style,
          textScaler: textScaler,
        );
        final tagged = await pumpAndMeasure(
          tester,
          '[url][url]aaa[/url][/url]',
          style: style,
          textScaler: textScaler,
        );

        expect(plain.$2, const Size(180, 60));
        expect(tagged, plain);
      });
    });

    testWidgets("isn't called for a tag without text", (tester) async {
      await pumpMarkup(
        tester,
        'a[url][b][/b][/url]',
        tagFactories: {'url': factory},
      );

      expect(calls, isEmpty);
    });
  });
}
