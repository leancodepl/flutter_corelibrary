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
