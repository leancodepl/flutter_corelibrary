## 4.0.0

- **Breaking:** Migrate from the SDK's Material library to [`material_ui`](https://pub.dev/packages/material_ui). Apps that still use `MaterialApp` from `package:flutter/material.dart` no longer pass their theme and localizations to the debug page
- **Breaking:** Upgrade `sensors_plus` dependency to `^7.0.0`. Android apps now need Android Gradle Plugin 8.12.1 or newer
- **Breaking:** Bump minimum Flutter version to 3.47.0
- **Breaking:** Bump minimum Dart version to 3.13.0

## 3.1.5

- Fix opening a second debug page when one is already open

## 3.1.4

- Fix garbled non-ASCII characters in logged response bodies
- Bump minimum `http` version to 1.4.0

## 3.1.3

- Fix illegible text on log tiles, the log details app bar and the entry button in apps whose theme foregrounds don't happen to contrast with them.

## 3.1.2

- Upgrade `share_plus` dependency to `^13.2.0`
- Fix share buttons on iOS and macOS
- Bump minimum Flutter version to 3.38.0
- Bump minimum Dart version to 3.10.0

## 3.1.1

- Fix decoding non-UTF8 data in requests.

## 3.1.0

- Add clear button to logs inspector for clearing requests and logs

## 3.0.0

- **Breaking:** Fix navigation inside the debug page.
  - `DebugPageController` now requires a navigator key.
  - `DebugPageController`'s `navigatorObserver` now needs to be passed to the app widget.
- Debug page now uses the app's global theme.

## 2.2.0

- Revamped log details: organized UI with error objects, sequence numbers, zone info, and full scrollable stack traces.
- Sharing now includes complete log context, not just the message.
- Updated example app with comprehensive test logs and FlutterError simulations.

## 2.1.3

- Fix a bug causing an exception on web (#466)

## 2.1.2

- Fix logging response bodies

## 2.1.1

- Downgrade `sensors_plus` dependency to `^6.0.0`
- Downgrade `share_plus` dependency to `^10.0.0`

## 2.1.0

- Bump minimum Flutter version to 3.27.0
- Bump minimum Dart version to 3.6.0
- Bump `sensors_plus` dependency to `^6.1.1`
- Bump `share_plus` dependency to `^10.1.4`
- Bump `leancode_lint` dependency to `^15.0.0`

## 2.0.0

- Bump `rxdart` dependency to `^0.28.0`
- **Breaking:** Bump minimum Dart version to 3.5.0
- Bump `custom_lint` dependency to `^0.7.0`
- Bump `leancode_lint` dependency to `^14.0.0`

## 1.0.2

- Vendor shake package to avoid using obsolete version of sensors_plus

## 1.0.1

- Fix screenshots in README.md

## 1.0.0

- Initial release
