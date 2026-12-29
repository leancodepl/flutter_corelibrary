## 0.2.0

- Stop importing the SDK's Material library, which is deprecated since Flutter 3.47. The package only needs `package:flutter/widgets.dart`.
- **Breaking:** Bump `firebase_analytics` to `^13.0.0` and `firebase_core` to `^5.0.0`. They need Android `minSdk` 24 and use the Firebase iOS SDK 13 and Android SDK 35.
- **Breaking:** Bump minimum Flutter version to 3.47.0 and minimum Dart version to 3.13.0.
- Add an example.

## 0.1.1

- Bump `firebase_analytics` to `^12.2.0`.
- Bump `firebase_core` to `^4.6.0`.

## 0.1.0

- Initial release with Firebase Analytics implementation
- `FirebaseLeanAnalytics` class
- `FirebaseAnalyticsNavigationObserver` for automatic screen tracking

