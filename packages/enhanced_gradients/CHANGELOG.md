## 2.0.1

- Fix the declared minimum versions. The package has needed Flutter 3.27 (Dart 3.6) since 2.0.0, but `pubspec.yaml` still allowed older ones.
- Stop importing `package:flutter/material.dart`, which is deprecated since Flutter 3.47.
- Rewrite the README: button color transitions, more examples, and when not to use HCT.
- Suggest values for `approximationSubdivisions` in the `.enhanced()` docs.

## 2.0.0

- BREAKING CHANGE: Raise minimum Flutter version to 3.27.0, which supports wide gamut color spaces.

## 1.0.2

- Remove dependency on HctSolver and use Hct instead.

## 1.0.1

- Expand readme and the example app.

## 1.0.0

No changes since 1.0.0-rc1

## 1.0.0-rc1

- Initial release with EnhancedLinearGradient, EnhancedRadialGradient, EnhancedSweepGradient and HctColorTween.
