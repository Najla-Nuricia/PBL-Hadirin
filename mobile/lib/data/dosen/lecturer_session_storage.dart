import 'package:shared_preferences/shared_preferences.dart';

import '../auth/secure_auth_session_store.dart';
import 'lecturer_account.dart';

abstract final class LecturerSessionStorage {
  static const _role = 'lecturer';

  static Future<void> save(
    LecturerAccount account,
    String? token, {
    String? refreshToken,
    DateTime? expiresAt,
  }) async {
    await defaultAuthSessionStore.write(
      _role,
      createStoredSession(
        accessToken: token,
        refreshToken: refreshToken,
        expiresAt: expiresAt,
        account: {
          'email': account.email,
          'staffId': account.staffId,
          'fullName': account.fullName,
          'phoneNumber': account.phoneNumber,
          'role': account.role,
        },
        localPassword: token == null ? account.password : null,
      ),
    );
    await _clearLegacySession();
  }

  static Future<
    ({
      LecturerAccount account,
      String? token,
      String? refreshToken,
      DateTime? expiresAt,
    })?
  >
  load() async {
    await _clearLegacySession();
    final session = await defaultAuthSessionStore.read(_role);
    if (session == null) return null;
    if (isStoredSessionExpired(session)) {
      await clear();
      return null;
    }

    final accountData = session['account'];
    if (accountData is! Map<String, dynamic>) {
      await clear();
      return null;
    }
    final email = accountData['email'];
    if (email is! String || email.isEmpty) {
      await clear();
      return null;
    }

    final expiry = session['expires_at'];
    final token = session['access_token'] as String?;
    return (
      account: LecturerAccount(
        staffId: accountData['staffId'] as String? ?? '',
        fullName: accountData['fullName'] as String? ?? 'Dosen',
        email: email,
        password: token == null
            ? session['local_password'] as String? ?? ''
            : '',
        phoneNumber: accountData['phoneNumber'] as String? ?? '',
        role: accountData['role'] as String? ?? 'Dosen',
        token: token,
      ),
      token: token,
      refreshToken: session['refresh_token'] as String?,
      expiresAt: expiry is int
          ? DateTime.fromMillisecondsSinceEpoch(expiry)
          : null,
    );
  }

  static Future<void> clear() async {
    await defaultAuthSessionStore.delete(_role);
    await _clearLegacySession();
  }

  static Future<void> _clearLegacySession() async {
    if (defaultAuthSessionStore is MemoryAuthSessionStore) return;
    final prefs = await SharedPreferences.getInstance();
    for (final key in [
      'email',
      'staffId',
      'fullName',
      'password',
      'phoneNumber',
      'role',
      'token',
    ]) {
      await prefs.remove('lecturer_session.$key');
    }
  }
}
