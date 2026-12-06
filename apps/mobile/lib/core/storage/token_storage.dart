import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  factory AuthTokens.fromJson(Map<String, dynamic> json) =>
      AuthTokens(accessToken: json['access_token'] as String, refreshToken: json['refresh_token'] as String);

  final String accessToken;
  final String refreshToken;
}

/// Порт хранилища токенов: в приложении — Keystore/Keychain, в тестах — память.
abstract interface class TokenStorage {
  Future<AuthTokens?> read();
  Future<void> write(AuthTokens tokens);
  Future<void> clear();
  Future<String> deviceId();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _access = 'auth.access';
  static const _refresh = 'auth.refresh';
  static const _device = 'device.id';

  @override
  Future<AuthTokens?> read() async {
    final access = await _storage.read(key: _access);
    final refresh = await _storage.read(key: _refresh);
    if (access == null || refresh == null) return null;
    return AuthTokens(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    await _storage.write(key: _access, value: tokens.accessToken);
    await _storage.write(key: _refresh, value: tokens.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
  }

  /// Стабильный id установки: одна сессия на устройство на backend.
  @override
  Future<String> deviceId() async {
    final existing = await _storage.read(key: _device);
    if (existing != null) return existing;
    final id = generateDeviceId();
    await _storage.write(key: _device, value: id);
    return id;
  }
}

class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this._tokens]);

  AuthTokens? _tokens;
  final String _deviceId = generateDeviceId();

  @override
  Future<AuthTokens?> read() async => _tokens;
  @override
  Future<void> write(AuthTokens tokens) async => _tokens = tokens;
  @override
  Future<void> clear() async => _tokens = null;
  @override
  Future<String> deviceId() async => _deviceId;
}

String generateDeviceId() {
  final now = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final rnd = Object.hash(now, DateTime.now().millisecond, identityHashCode(Object())).toUnsigned(32).toRadixString(36);
  return 'and-$now-$rnd';
}
