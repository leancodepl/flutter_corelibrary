# login_client_flutter

[![login_client_flutter pub.dev badge][pub-badge]][pub-badge-link]
[![login_client_flutter continuous integration badge][build-badge]][build-badge-link]

[flutter_secure_storage] implementation of a `CredentialsStorage` for the [login_client] package.

## Usage

```dart
final loginClient = LoginClient(
  credentialsStorage: const FlutterSecureCredentialsStorage(),
  // ...
);
```

### Custom configuration

Pass your own `FlutterSecureStorage` to configure platform-specific options:

```dart
final loginClient = LoginClient(
  credentialsStorage: const FlutterSecureCredentialsStorage(
    storage: FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  ),
  // ...
);
```

## Upgrading `flutter_secure_storage`

This package accepts `flutter_secure_storage` 9, 10 and 11, but on Android version 11 can't read credentials saved by version 9. **Going straight from 9 to 11 signs your users out.**

Only version 10 can move the credentials to the new encryption. If your app uses version 9, limit it to 10 in your `pubspec.yaml`, even if you don't use the package directly:

```yaml
dependencies:
  flutter_secure_storage: ^10.0.0
```

Move to 11 once most of your users have opened a release with version 10. Anyone who skips that release is signed out.

## Android `javax.crypto.BadPaddingException`

Exclude Flutter Secure Storage from Android full backup.

```xml
<!-- AndroidManifest.xml -->

    <application
        ...
        android:fullBackupContent="@xml/backup_rules">
```

```xml
<!-- res/xml/backup_rules.xml -->

<?xml version="1.0" encoding="utf-8"?>
<full-backup-content>
    <exclude domain="sharedpref" path="FlutterSecureStorage" />
</full-backup-content>
```

[pub-badge]: https://img.shields.io/pub/v/login_client_flutter
[pub-badge-link]: https://pub.dev/packages/login_client_flutter
[build-badge]: https://img.shields.io/github/actions/workflow/status/leancodepl/flutter_corelibrary/login_client_flutter-test.yml?branch=master
[build-badge-link]: https://github.com/leancodepl/flutter_corelibrary/actions/workflows/login_client_flutter-test.yml
[flutter_secure_storage]: https://github.com/mogol/flutter_secure_storage
[login_client]: https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/login_client
