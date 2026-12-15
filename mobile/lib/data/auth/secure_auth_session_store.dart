import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class AuthSessionStore {
  Future<Map<String, Object?>?> read(String role);
  Future<void> write(String role, Map<String, Object?> session);
  Future<void> delete(String role);
  Future<String?> readActiveRole();
}

class SecureAuthSessionStore implements AuthSessionStore {
  const SecureAuthSessionStore([
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  ]) : _storage = storage;

  final FlutterSecureStorage _storage;

  String _key(String role) => 'hadirin.auth.session.$role';

  @override
  Future<Map<String, Object?>?> read(String role) async {
    final value = await _storage.read(key: _key(role));
    if (value == null) return null;
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) return null;
    return Map<String, Object?>.from(decoded);
  }

  @override
  Future<void> write(String role, Map<String, Object?> session) async {
    await _storage.write(key: _key(role), value: jsonEncode(session));
    if (role != 'active-role') {
      await _storage.write(
        key: _key('active-role'),
        value: jsonEncode({'role': role}),
      );
    }
  }

  @override
  Future<void> delete(String role) async {
    await _storage.delete(key: _key(role));
    if (role == 'active-role') return;
    if (await readActiveRole() == role) {
      await _storage.delete(key: _key('active-role'));
    }
  }

  @override
  Future<String?> readActiveRole() async =>
      (await read('active-role'))?['role'] as String?;
}

class MemoryAuthSessionStore implements AuthSessionStore {
  static final Map<String, Map<String, Object?>> _sessions = {};

  static void clearAll() => _sessions.clear();

  @override
  Future<Map<String, Object?>?> read(String role) async {
    final session = _sessions[role];
    return session == null ? null : Map<String, Object?>.from(session);
  }

  @override
  Future<void> write(String role, Map<String, Object?> session) async {
    _sessions[role] = Map<String, Object?>.from(session);
    if (role != 'active-role') {
      _sessions['active-role'] = {'role': role};
    }
  }

  @override
  Future<void> delete(String role) async {
    _sessions.remove(role);
    if (role != 'active-role' && _sessions['active-role']?['role'] == role) {
      _sessions.remove('active-role');
    }
  }

  @override
  Future<String?> readActiveRole() async =>
      _sessions['active-role']?['role'] as String?;
}

bool get _isFlutterTest =>
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

final AuthSessionStore defaultAuthSessionStore = _isFlutterTest
    ? MemoryAuthSessionStore()
    : const SecureAuthSessionStore();

Map<String, Object?> createStoredSession({
  required String? accessToken,
  String? refreshToken,
  DateTime? expiresAt,
  required Map<String, Object?> account,
  String? localPassword,
}) => {
  'access_token': accessToken,
  'refresh_token': refreshToken,
  'expires_at': expiresAt?.millisecondsSinceEpoch,
  'account': account,
  'local_password': ?localPassword,
};

bool isStoredSessionExpired(Map<String, Object?> session) {
  final expiresAt = session['expires_at'];
  if (expiresAt is! int) return false;
  return !DateTime.fromMillisecondsSinceEpoch(expiresAt)
      .isAfter(DateTime.now());
}

DateTime? jwtExpiresAt(String? token) {
  if (token == null) return null;
  final segments = token.split('.');
  if (segments.length != 3) return null;

  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(segments[1]))),
    );
    if (payload is! Map<String, dynamic>) return null;
    final expiry = payload['exp'];
    if (expiry is! num) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      expiry.toInt() * Duration.millisecondsPerSecond,
    );
  } on FormatException {
    return null;
  }
}
