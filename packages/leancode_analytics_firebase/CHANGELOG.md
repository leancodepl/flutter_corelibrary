## Unreleased

- Stop importing the SDK's Material library, which is deprecated since Flutter 3.47. The package only needs `package:flutter/widgets.dart`.
- Support `firebase_analytics` 13 and `firebase_core` 5. They need Android `minSdk` 24 and use the Firebase iOS SDK 13 and Android SDK 35.
- Add an example.

## 0.1.1

- Bump `firebase_analytics` to `^12.2.0`.
- Bump `firebase_core` to `^4.6.0`.

## 0.1.0

- Initial release with Firebase Analytics implementation
- `FirebaseLeanAnalytics` class
- `FirebaseAnalyticsNavigationObserver` for automatic screen tracking

