## 1.0.6-alpha

- **Breaking:** Bump minimum Flutter version to 3.47.0 and minimum Dart version to 3.13.0
- Log errors from Android's in-app update during a version check instead of leaving them uncaught
- Migrate from the SDK's Material library to [`material_ui`](https://pub.dev/packages/material_ui). It only affects the default loading indicator shown while Android's in-app update starts: under a `MaterialApp` from `package:flutter/material.dart` it no longer uses that app's theme. Pass `androidSystemUILoadingIndicator` to use your own

## 1.0.5-alpha

- Upgrade `in_app_update` to `^5.0.0`
- Require Flutter `>=3.44.0` and Dart `>=3.12.0`, as mandated by `in_app_update` 5.0.0

## 1.0.4-alpha

- Upgrade `leancode_contracts` to `^0.10.0` and `leancode_contracts_generator` to `^0.19.0`
- Drop the now-unused `json_serializable` dev dependency

## 1.0.3-alpha

- Upgrade `leancode_contracts` dependency to `^0.9.0`
- Upgrade `leancode_contracts_generator` dev dependency to `^0.18.0`
- Upgrade `Leancode.ForceUpdate.Contracts` to `10.0.2860`
- Regenerate contracts

## 1.0.2-alpha

- Upgrade `package_info_plus` dependency to `^10.2.0`

## 1.0.1-alpha

- Fix: don't check for updates when the app is not in the foreground

## 1.0.0-alpha

Initial release
