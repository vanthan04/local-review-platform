import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

@immutable
class TokenPair {
  const TokenPair({required this.accessToken, required this.refreshToken});

  factory TokenPair.fromJson(Map<String, dynamic> json) => TokenPair(
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
  );

  final String accessToken;
  final String refreshToken;

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };
}

/// Encrypted key-value storage, replaced by a fake in tests.
abstract interface class SecureStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class DeviceSecureStorage implements SecureStorage {
  const DeviceSecureStorage();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Holds the tokens of the signed-in user and notifies when they change.
class TokenStore extends ChangeNotifier {
  TokenStore(this._storage);

  static const _key = 'auth_tokens';

  final SecureStorage _storage;
  TokenPair? _current;

  TokenPair? get current => _current;

  /// Reads the saved tokens once at start-up.
  Future<TokenPair?> restore() async {
    try {
      final saved = await _storage.read(_key);
      if (saved != null) {
        _current = TokenPair.fromJson(
          jsonDecode(saved) as Map<String, dynamic>,
        );
      }
    } on Object {
      // Unreadable data, for example after the device key changed: sign in again.
      await _storage.delete(_key);
    }
    return _current;
  }

  Future<void> save(TokenPair tokens) async {
    _current = tokens;
    notifyListeners();
    await _storage.write(_key, jsonEncode(tokens.toJson()));
  }

  Future<void> clear() async {
    _current = null;
    notifyListeners();
    await _storage.delete(_key);
  }
}

final secureStorageProvider = Provider<SecureStorage>(
  (ref) => const DeviceSecureStorage(),
);

final tokenStoreProvider = Provider<TokenStore>((ref) {
  final store = TokenStore(ref.watch(secureStorageProvider));
  ref.onDispose(store.dispose);
  return store;
});
