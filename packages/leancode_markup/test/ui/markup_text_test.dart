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
      expect((child as RichText).text.toPlainText(), 'aaa bbb ccc');
    });

    testWidgets('gets a child styled by the tags around it', (tester) async {
      await pumpMarkup(
        tester,
        '[b][i][url]aaa[/url][/i][/b]',
        tagFactories: {'url': factory},
      );

      final (child, _) = calls.single;
      expect(
        (child as RichText).text,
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
