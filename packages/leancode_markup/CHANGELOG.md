## Unreleased

- Parse the markup in `MarkupText` only when it changes, instead of on every build.

## 0.3.0

- **Breaking:** Apply `MarkupText.style` and the surrounding `DefaultTextStyle` to text inside tags with a factory. Before, such text fell back to Flutter's defaults: size 14 and, unless a tag set a color, white.
- Build nested text spans that follow the nesting of tags, instead of a flat list. ([#250](https://github.com/leancodepl/flutter_corelibrary/issues/250))
  - A tag factory is now called once per tag, with everything inside the tag as its child. Before, a tag with other tags inside, like `[url]a [b]b[/b][/url]`, called it separately for each piece of text. The whole tag is now one widget, so a line can't break between those pieces.
  - A tag style with `inherit: false` no longer resets the styles of the tags around it.

## 0.2.0

- **Breaking:** Bump minimum Flutter version to 3.47.0 and minimum Dart version to 3.13.0.
- Stop importing the SDK's Material library, which is deprecated since Flutter 3.47. The package only needs `package:flutter/widgets.dart`.
- Support `petitparser` 7 and `equatable` 3. The minimum `equatable` version is now 2.1.0.
- Don't rebuild every `MarkupText` when `DefaultMarkupTheme` rebuilds with the same styles and factories in new collections.

## 0.1.0

- Add `style` parameter to `MarkupText`.
- Bump `leancode_lint` dev dependency to `12.0.0`.
- Bump `custom_lint` dev dependency to `0.6.4`.

## 0.0.1

- Initial version of the library
