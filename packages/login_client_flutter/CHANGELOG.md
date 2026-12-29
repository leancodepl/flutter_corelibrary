# 4.2.0

- Add an optional `storage` parameter to `FlutterSecureCredentialsStorage` for passing a configured `FlutterSecureStorage`.
- Export `flutter_secure_storage`.

# 4.1.0

- Bump minimum Flutter version to 3.47.0 and minimum Dart version to 3.13.0.
- Add an example.

# 4.0.0

- **Breaking:** Increase `flutter_secure_storage` version range to `>=9.0.0 <12.0.0`. **On Android, going from 9 straight to 11 signs users out.** Release your app with version 10 first, see [Upgrading `flutter_secure_storage`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/login_client_flutter#upgrading-flutter_secure_storage).
- Bump `leancode_lint` dev dependency to `>=20.0.0 <29.0.0` and remove `custom_lint`.

# 3.0.0

- Bump `flutter` version range to `>=3.10.0`.
- Bump `login_client` dependency to `3.0.0`.
- Bump `leancode_lint` dev dependency to `8.0.0`. (#230)

# 2.0.1+1

- Fix build badge in README.

# 2.0.1

- Increase `flutter_secure_storage` version range to `>=4.2.0 <6.0.0`.

# 2.0.0

- **Breaking:** Migrate to null-safety.
- **Breaking:** Bump minimum Dart version to 2.12.
- **Breaking:** Bump minimum Flutter version to 2.0.

# 1.0.1

- Fix reading null credentials.

# 1.0.0

- First release.
