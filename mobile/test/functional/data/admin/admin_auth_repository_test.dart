import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/admin/admin_auth_repository.dart';
import 'package:mobile/data/auth/secure_auth_session_store.dart';

void main() {
  setUp(MemoryAuthSessionStore.clearAll);

  http.Response jsonResponse(Map<String, dynamic> body, [int status = 200]) =>
      http.Response(
        jsonEncode(body),
        status,
        headers: {'Content-Type': 'application/json'},
      );

  test('login admin sukses menyimpan JWT dan profil dari backend', () async {
    final repository = AdminAuthRepository(
      allowDemoFallback: false,
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/auth/admin/login');
        expect(jsonDecode(request.body), {
          'username': 'adminhadirin',
          'password': 'admin123',
        });
        return jsonResponse({
          'username': 'adminhadirin',
          'name': 'Administrator',
          'role': 'Admin',
          'token': 'jwt-admin',
          'access_token': 'jwt-admin',
          'expires_in': 86400,
        });
      }),
    );

    final account = await repository.login(
      username: 'adminhadirin',
      password: 'admin123',
    );

    expect(account?.username, 'adminhadirin');
    expect(account?.role, 'Admin');
    expect(account?.expiresIn, 86400);
    expect(repository.currentAccessToken, 'jwt-admin');
    expect(repository.hasRemoteSession, isTrue);
    expect(repository.currentAccount?.isAdmin, isTrue);
  });

  test('kredensial ditolak backend melempar error tanpa fallback', () async {
    final repository = AdminAuthRepository(
      allowDemoFallback: false,
      httpClient: MockClient((_) async {
        return jsonResponse({
          'detail': 'Username atau password admin salah.',
          'code': 'unauthorized',
        }, 401);
      }),
    );

    expect(
      () => repository.login(username: 'salah', password: 'salah'),
      throwsA(
        isA<AdminRemoteApiException>().having(
          (e) => e.message,
          'message',
          'Username atau password admin salah.',
        ),
      ),
    );
    expect(repository.currentAccessToken, isNull);
  });

  test(
    'loadProfile memakai Bearer token dan membersihkan sesi saat 401',
    () async {
      final requests = <Uri>[];
      final repository = AdminAuthRepository(
        allowDemoFallback: false,
        httpClient: MockClient((request) async {
          requests.add(request.url);
          if (request.url.path == '/auth/admin/login') {
            return jsonResponse({
              'username': 'adminhadirin',
              'role': 'Admin',
              'access_token': 'jwt-admin',
            });
          }
          expect(request.headers['Authorization'], 'Bearer jwt-admin');
          return jsonResponse({'detail': 'Token expired'}, 401);
        }),
      );

      await repository.login(username: 'adminhadirin', password: 'admin123');
      final profile = await repository.loadProfile();

      expect(profile, isNull);
      expect(repository.hasRemoteSession, isFalse);
      expect(requests.last.path, '/auth/admin/me');
    },
  );

  test('email dan kata sandi admin dapat diperbarui pada sesi demo', () async {
    final repository = AdminAuthRepository(
      httpClient: MockClient((_) async => http.Response('', 400)),
    );
    await repository.login(username: 'admin', password: '123');

    await repository.updateEmail('admin.baru@hadirin.polinema.ac.id');
    expect(
      repository.currentAccount?.email,
      'admin.baru@hadirin.polinema.ac.id',
    );

    expect(
      await repository.changePassword(
        currentPassword: 'salah',
        newPassword: 'rahasia123',
      ),
      isFalse,
    );
    expect(
      await repository.changePassword(
        currentPassword: '123',
        newPassword: 'rahasia123',
      ),
      isTrue,
    );
    final restored = AdminAuthRepository();
    await restored.restoreSession();
    expect(
      await restored.changePassword(
        currentPassword: 'rahasia123',
        newPassword: 'rahasia456',
      ),
      isTrue,
    );
    expect(
      await restored.changePassword(
        currentPassword: 'rahasia123',
        newPassword: 'rahasia789',
      ),
      isFalse,
    );
  });

  test('updateEmail mengirim PUT change-email dengan Bearer token', () async {
    final repository = AdminAuthRepository(
      allowDemoFallback: false,
      httpClient: MockClient((request) async {
        if (request.url.path == '/auth/admin/login') {
          return jsonResponse({
            'username': 'adminhadirin',
            'role': 'Admin',
            'access_token': 'jwt-admin',
          });
        }
        expect(request.method, 'PUT');
        expect(request.url.path, '/auth/admin/change-email');
        expect(request.headers['Authorization'], 'Bearer jwt-admin');
        expect(jsonDecode(request.body), {
          'new_email': 'admin.baru@hadirin.polinema.ac.id',
          'current_password': 'admin123',
        });
        return jsonResponse({'message': 'Email admin berhasil diubah.'});
      }),
    );
    await repository.login(username: 'adminhadirin', password: 'admin123');

    final changed = await repository.updateEmail(
      'Admin.Baru@Hadirin.Polinema.Ac.Id',
      currentPassword: 'admin123',
    );

    expect(changed, isTrue);
    expect(
      repository.currentAccount?.email,
      'admin.baru@hadirin.polinema.ac.id',
    );
  });

  test(
    'updateEmail melempar detail backend saat email sudah dipakai',
    () async {
      final repository = AdminAuthRepository(
        allowDemoFallback: false,
        httpClient: MockClient((request) async {
          if (request.url.path == '/auth/admin/login') {
            return jsonResponse({
              'username': 'adminhadirin',
              'role': 'Admin',
              'access_token': 'jwt-admin',
            });
          }
          return jsonResponse({
            'detail': 'Email sudah digunakan oleh akun lain.',
            'code': 'conflict',
          }, 409);
        }),
      );
      await repository.login(username: 'adminhadirin', password: 'admin123');

      expect(
        () => repository.updateEmail(
          'dipakai@hadirin.polinema.ac.id',
          currentPassword: 'admin123',
        ),
        throwsA(
          isA<AdminRemoteApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having(
                (e) => e.message,
                'message',
                'Email sudah digunakan oleh akun lain.',
              ),
        ),
      );
    },
  );

  test(
    'changePassword mengirim PUT change-password dengan Bearer token',
    () async {
      final repository = AdminAuthRepository(
        allowDemoFallback: false,
        httpClient: MockClient((request) async {
          if (request.url.path == '/auth/admin/login') {
            return jsonResponse({
              'username': 'adminhadirin',
              'role': 'Admin',
              'access_token': 'jwt-admin',
            });
          }
          expect(request.method, 'PUT');
          expect(request.url.path, '/auth/admin/change-password');
          expect(request.headers['Authorization'], 'Bearer jwt-admin');
          expect(jsonDecode(request.body), {
            'current_password': 'admin123',
            'new_password': 'rahasia456',
            'confirm_password': 'rahasia456',
          });
          return jsonResponse({'message': 'Password admin berhasil diubah.'});
        }),
      );
      await repository.login(username: 'adminhadirin', password: 'admin123');

      final changed = await repository.changePassword(
        currentPassword: 'admin123',
        newPassword: 'rahasia456',
        confirmPassword: 'rahasia456',
      );

      expect(changed, isTrue);
    },
  );

  test('changePassword melempar detail backend saat password salah', () async {
    final repository = AdminAuthRepository(
      allowDemoFallback: false,
      httpClient: MockClient((request) async {
        if (request.url.path == '/auth/admin/login') {
          return jsonResponse({
            'username': 'adminhadirin',
            'role': 'Admin',
            'access_token': 'jwt-admin',
          });
        }
        return jsonResponse({
          'detail': 'Password saat ini tidak sesuai.',
          'code': 'bad_request',
        }, 400);
      }),
    );
    await repository.login(username: 'adminhadirin', password: 'admin123');

    expect(
      () => repository.changePassword(
        currentPassword: 'salah',
        newPassword: 'rahasia456',
      ),
      throwsA(
        isA<AdminRemoteApiException>().having(
          (e) => e.message,
          'message',
          'Password saat ini tidak sesuai.',
        ),
      ),
    );
  });

  test('changePassword remote menolak 400 kosong, 401, 422 list detail, 500, dan error jaringan tanpa fallback lokal', () async {
    var nextResponse = () async => http.Response('', 400);
    final repository = AdminAuthRepository(
      allowDemoFallback: true,
      httpClient: MockClient((request) async {
        if (request.url.path == '/auth/admin/login') {
          return jsonResponse({
            'username': 'adminhadirin',
            'role': 'Admin',
            'access_token': 'jwt-admin',
          });
        }
        return nextResponse();
      }),
    );
    await repository.login(username: 'adminhadirin', password: 'admin123');

    // 400 body kosong tidak boleh jatuh ke fallback lokal.
    await expectLater(
      repository.changePassword(
        currentPassword: 'admin123',
        newPassword: 'rahasia456',
      ),
      throwsA(
        isA<AdminRemoteApiException>().having(
          (e) => e.statusCode,
          'statusCode',
          400,
        ),
      ),
    );

    // 401 token kedaluwarsa.
    nextResponse = () async =>
        jsonResponse({'detail': 'Sesi login telah berakhir.'}, 401);
    await expectLater(
      repository.changePassword(
        currentPassword: 'admin123',
        newPassword: 'rahasia456',
      ),
      throwsA(
        isA<AdminRemoteApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', 'Sesi login telah berakhir.'),
      ),
    );

    // 422 dengan detail berupa list dari FastAPI Pydantic tidak crash.
    nextResponse = () async => http.Response(
      jsonEncode({
        'detail': [
          {
            'loc': ['body', 'new_password'],
            'msg': 'String should have at least 6 characters',
          },
        ],
      }),
      422,
    );
    await expectLater(
      repository.changePassword(
        currentPassword: 'admin123',
        newPassword: 'short',
      ),
      throwsA(
        isA<AdminRemoteApiException>().having(
          (e) => e.statusCode,
          'statusCode',
          422,
        ),
      ),
    );

    // 500 error server.
    nextResponse = () async => jsonResponse({'detail': 'Internal error'}, 500);
    await expectLater(
      repository.changePassword(
        currentPassword: 'admin123',
        newPassword: 'rahasia456',
      ),
      throwsA(
        isA<AdminRemoteApiException>().having(
          (e) => e.statusCode,
          'statusCode',
          500,
        ),
      ),
    );

    // Error jaringan.
    nextResponse = () async => throw Exception('SocketException');
    await expectLater(
      repository.changePassword(
        currentPassword: 'admin123',
        newPassword: 'rahasia456',
      ),
      throwsA(isA<AdminRemoteApiException>()),
    );
  });

  test('changePassword demo tanpa sesi aktif mengembalikan false', () async {
    final repository = AdminAuthRepository(useRemoteApi: false);
    expect(
      await repository.changePassword(
        currentPassword: '123',
        newPassword: 'rahasia456',
      ),
      isFalse,
    );
  });

  test('fallback demo tetap tersedia untuk QA offline', () async {
    final repository = AdminAuthRepository(
      allowDemoFallback: true,
      httpClient: MockClient((_) async => http.Response('', 400)),
    );

    final account = await repository.login(username: 'admin', password: '123');
    expect(account?.username, 'admin');
    expect(repository.hasRemoteSession, isFalse);
  });

  test('restores a saved session and clears an expired session', () async {
    final sessionStore = MemoryAuthSessionStore();
    final repository = AdminAuthRepository(
      allowDemoFallback: false,
      sessionStore: sessionStore,
      httpClient: MockClient((request) async {
        return jsonResponse({
          'username': 'adminhadirin',
          'name': 'Administrator',
          'role': 'Admin',
          'access_token': 'jwt-admin',
          'expires_in': 86400,
        });
      }),
    );
    await repository.login(username: 'adminhadirin', password: 'admin123');

    final restored = AdminAuthRepository(
      sessionStore: sessionStore,
      allowDemoFallback: false,
    );
    await restored.restoreSession();

    expect(restored.currentAccessToken, 'jwt-admin');
    expect(restored.currentAccount?.username, 'adminhadirin');
    expect(await sessionStore.readActiveRole(), 'admin');

    await sessionStore.write(
      'admin',
      createStoredSession(
        accessToken: 'expired-token',
        expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
        account: {'username': 'adminhadirin'},
      ),
    );
    final expired = AdminAuthRepository(sessionStore: sessionStore);
    await expired.restoreSession();

    expect(expired.currentAccount, isNull);
    expect(await sessionStore.read('admin'), isNull);
  });
}
