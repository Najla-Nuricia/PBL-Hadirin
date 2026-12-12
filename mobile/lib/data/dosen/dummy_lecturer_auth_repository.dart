import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../api_config.dart';
import '../auth/secure_auth_session_store.dart';
import 'lecturer_account.dart';
import 'lecturer_session_storage.dart';

class WrongPasswordException implements Exception {
  const WrongPasswordException();

  @override
  String toString() => 'WrongPasswordException';
}

class LecturerRemoteApiException implements Exception {
  const LecturerRemoteApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Auth dosen: `POST /auth/dosen/login` bila `useRemoteApi` aktif,
/// dengan fallback akun demo untuk prototype/QA saat backend tidak tersedia.
class DummyLecturerAuthRepository extends ChangeNotifier {
  DummyLecturerAuthRepository({
    Iterable<LecturerAccount> seedAccounts = const [demoAccount],
    this.latency = const Duration(milliseconds: 600),
    http.Client? httpClient,
    this.useRemoteApi = false,
  }) : _accounts = {
         for (final account in seedAccounts) _key(account.email): account,
       },
       _client = httpClient ?? http.Client();

  static const demoAccount = LecturerAccount(
    staffId: '1985061520121003',
    fullName: 'Dr. Andi Pratama, S.T., M.Kom.',
    email: 'dosen@hadirin.id',
    password: 'dosen123',
    phoneNumber: '0812 3456 7890',
  );

  static const _requestTimeout = Duration(seconds: 8);

  final Duration latency;
  final bool useRemoteApi;
  final Map<String, LecturerAccount> _accounts;
  final http.Client _client;

  String? currentAccessToken;
  String? currentRefreshToken;
  DateTime? currentTokenExpiresAt;
  LecturerAccount? _currentAccount;

  LecturerAccount? get currentAccount => _currentAccount;

  Future<void> restoreSession() async {
    final savedSession = await LecturerSessionStorage.load();
    if (savedSession == null) return;

    _accounts[_key(savedSession.account.email)] = savedSession.account;
    currentAccessToken = savedSession.token;
    currentRefreshToken = savedSession.refreshToken;
    currentTokenExpiresAt = savedSession.expiresAt;
    _currentAccount = savedSession.account;
    notifyListeners();
  }

  bool get hasRemoteSession => useRemoteApi && currentAccessToken != null;

  static String _key(String email) => email.trim().toLowerCase();

  bool _isFlutterMockHttpResponse(http.Response response) =>
      response.statusCode == 400 && response.body.trim().isEmpty;

  String _extractDetail(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String) return detail;
      }
    } catch (_) {}
    return fallback;
  }

  Future<LecturerAccount?> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _key(email);
    LecturerAccount? remoteAccount;
    String? remoteToken;
    String? remoteRefreshToken;
    DateTime? remoteExpiresAt;
    var credentialsRejected = false;

    if (useRemoteApi) {
      try {
        final uri = Uri.parse('${ApiConfig.baseUrl}/auth/dosen/login');
        final response = await _client
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'email': normalizedEmail,
                'password': password,
              }),
            )
            .timeout(_requestTimeout);

        if (!_isFlutterMockHttpResponse(response)) {
          if (response.statusCode == 200 || response.statusCode == 201) {
            final data = jsonDecode(response.body) as Map<String, dynamic>;
            final token =
                (data['access_token'] as String?) ?? (data['token'] as String?);
            final account = LecturerAccount(
              staffId:
                  (data['staffId'] as String?) ??
                  (data['nip'] as String?) ??
                  '',
              fullName: (data['fullName'] as String?) ?? 'Dosen',
              email: (data['email'] as String?) ?? normalizedEmail,
              password: password,
              phoneNumber: (data['phoneNumber'] as String?) ?? '',
              role: (data['role'] as String?) ?? 'Dosen',
              token: token,
            );
            remoteAccount = account;
            remoteToken = token;
            remoteRefreshToken = data['refresh_token'] as String?;
            remoteExpiresAt = jwtExpiresAt(token);
          }
          // Kredensial ditolak backend. Jangan jatuh ke akun demo: pengguna
          // akan melihat profil dosen lain padahal login-nya gagal.
          else if (response.statusCode == 401 ||
              response.statusCode == 403 ||
              response.statusCode == 422) {
            currentAccessToken = null;
            _currentAccount = null;
            credentialsRejected = true;
          } else {
            throw LecturerRemoteApiException(
              _extractDetail(
                response,
                'Login dosen gagal (${response.statusCode}).',
              ),
              statusCode: response.statusCode,
            );
          }
        }
      } on LecturerRemoteApiException {
        rethrow;
      } catch (_) {
        // Backend tidak terjangkau → lanjut ke akun demo.
        currentAccessToken = null;
        _currentAccount = null;
      }
    }

    if (credentialsRejected) {
      notifyListeners();
      return null;
    }

    if (remoteAccount != null) {
      await LecturerSessionStorage.save(
        remoteAccount,
        remoteToken,
        refreshToken: remoteRefreshToken,
        expiresAt: remoteExpiresAt,
      );
      currentAccessToken = remoteToken;
      currentRefreshToken = remoteRefreshToken;
      currentTokenExpiresAt = remoteExpiresAt;
      _accounts[normalizedEmail] = remoteAccount;
      _currentAccount = remoteAccount;
      notifyListeners();
      return remoteAccount;
    }

    await Future<void>.delayed(latency);
    final account = _accounts[normalizedEmail];
    if (account == null || account.password != password) {
      currentAccessToken = null;
      _currentAccount = null;
      notifyListeners();
      return null;
    }
    await LecturerSessionStorage.save(
      account,
      currentAccessToken,
      refreshToken: currentRefreshToken,
      expiresAt: currentTokenExpiresAt,
    );
    _currentAccount = account;
    notifyListeners();
    return account;
  }

  Future<void> logout() async {
    await LecturerSessionStorage.clear();
    currentAccessToken = null;
    currentRefreshToken = null;
    currentTokenExpiresAt = null;
    _currentAccount = null;
    notifyListeners();
  }

  Future<LecturerAccount> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    final key = _key(email);

    // Sesi remote: password wajib diubah di Supabase Auth lewat backend. Tanpa
    // ini, UI melaporkan sukses padahal password lama tetap berlaku.
    if (useRemoteApi && currentAccessToken != null) {
      final account = _currentAccount;
      if (account == null || _key(account.email) != key) {
        throw const LecturerRemoteApiException(
          'Sesi dosen tidak sesuai. Silakan login ulang.',
        );
      }
      final uri = Uri.parse('${ApiConfig.baseUrl}/auth/dosen/change-password');
      late http.Response response;
      try {
        response = await _client
            .put(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $currentAccessToken',
              },
              body: jsonEncode({
                'current_password': currentPassword,
                'new_password': newPassword,
                'confirm_password': newPassword,
              }),
            )
            .timeout(_requestTimeout);
      } catch (_) {
        throw const LecturerRemoteApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
        );
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final updated = account.copyWith(password: newPassword);
        final accountKey = _key(account.email);
        await LecturerSessionStorage.save(
          updated,
          currentAccessToken,
          refreshToken: currentRefreshToken,
          expiresAt: currentTokenExpiresAt,
        );
        _accounts[accountKey] = updated;
        _currentAccount = updated;
        notifyListeners();
        return updated;
      }

      final detail = _extractDetail(
        response,
        'Gagal mengubah kata sandi (${response.statusCode}).',
      );
      final normalized = detail.toLowerCase();
      if (response.statusCode == 400 &&
          (normalized.contains('tidak sesuai') ||
              normalized.contains('salah'))) {
        throw const WrongPasswordException();
      }
      throw LecturerRemoteApiException(detail, statusCode: response.statusCode);
    }

    await Future<void>.delayed(latency);
    final account = _accounts[key];
    if (account == null || account.password != currentPassword) {
      throw const WrongPasswordException();
    }

    final updated = account.copyWith(password: newPassword);
    if (_currentAccount != null && _key(_currentAccount!.email) == key) {
      await LecturerSessionStorage.save(
        updated,
        currentAccessToken,
        refreshToken: currentRefreshToken,
        expiresAt: currentTokenExpiresAt,
      );
      _currentAccount = updated;
    }
    _accounts[key] = updated;
    return updated;
  }
}

final lecturerAuthRepository = DummyLecturerAuthRepository(useRemoteApi: true);
