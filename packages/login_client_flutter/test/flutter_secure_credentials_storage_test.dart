/*
 * AI-Provenance:
 *   model: unknown
 *   harness: Claude Code
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:login_client/login_client.dart';
import 'package:login_client_flutter/login_client_flutter.dart';

class _InMemorySecureStorage() extends FlutterSecureStorage {
  final values = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key] = value!;

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values.remove(key);
}

void main() {
  group('FlutterSecureCredentialsStorage', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    Future<void> verifySaveReadClear(CredentialsStorage storage) async {
      expect(await storage.read(), isNull);

      await storage.save(Credentials('token'));
      expect((await storage.read())?.accessToken, 'token');

      await storage.clear();
      expect(await storage.read(), isNull);
    }

    test(
      'saves, reads and clears credentials in the default storage',
      () async {
        await verifySaveReadClear(const FlutterSecureCredentialsStorage());
      },
    );

    test('saves, reads and clears credentials in a custom storage', () async {
      await verifySaveReadClear(
        FlutterSecureCredentialsStorage(storage: _InMemorySecureStorage()),
      );
    });

    test('uses only the custom storage when provided', () async {
      final customStorage = _InMemorySecureStorage();

      await FlutterSecureCredentialsStorage(storage: customStorage)
          .save(Credentials('token'));

      expect(customStorage.values, hasLength(1));
      expect(await const FlutterSecureCredentialsStorage().read(), isNull);
    });
  });
}
