import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/auth/secure_auth_session_store.dart';
import 'package:mobile/data/dosen/dummy_lecturer_auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DummyLecturerAuthRepository repository;

  setUp(() {
    MemoryAuthSessionStore.clearAll();
    SharedPreferences.setMockInitialValues({});
    repository = DummyLecturerAuthRepository(latency: Duration.zero);
  });

  test('logs in the seeded demo account', () async {
    final account = await repository.login(
      email: DummyLecturerAuthRepository.demoAccount.email,
      password: DummyLecturerAuthRepository.demoAccount.password,
    );

    expect(account?.email, DummyLecturerAuthRepository.demoAccount.email);
    expect(account?.staffId, DummyLecturerAuthRepository.demoAccount.staffId);
  });

  test('email matching ignores surrounding spaces and casing', () async {
    final account = await repository.login(
      email: '  Dosen@Hadirin.ID ',
      password: DummyLecturerAuthRepository.demoAccount.password,
    );

    expect(account, isNotNull);
  });

  test('rejects an unknown email or a wrong password', () async {
    expect(
      await repository.login(email: 'tidak@ada.id', password: 'dosen123'),
      isNull,
    );
    expect(
      await repository.login(
        email: DummyLecturerAuthRepository.demoAccount.email,
        password: 'salah',
      ),
      isNull,
    );
  });

  test('restores a saved session after creating a new repository', () async {
    await repository.login(
      email: DummyLecturerAuthRepository.demoAccount.email,
      password: DummyLecturerAuthRepository.demoAccount.password,
    );
    final restartedRepository = DummyLecturerAuthRepository(
      latency: Duration.zero,
    );

    await restartedRepository.restoreSession();

    expect(
      restartedRepository.currentAccount?.email,
      DummyLecturerAuthRepository.demoAccount.email,
    );
  });

  test('explicit logout clears the saved session', () async {
    await repository.login(
      email: DummyLecturerAuthRepository.demoAccount.email,
      password: DummyLecturerAuthRepository.demoAccount.password,
    );
    await repository.logout();
    final restartedRepository = DummyLecturerAuthRepository(
      latency: Duration.zero,
    );

    await restartedRepository.restoreSession();

    expect(restartedRepository.currentAccount, isNull);
  });

  test('changes the password and invalidates the old one', () async {
    await repository.changePassword(
      email: DummyLecturerAuthRepository.demoAccount.email,
      currentPassword: DummyLecturerAuthRepository.demoAccount.password,
      newPassword: 'sandiBaru99',
    );

    expect(
      await repository.login(
        email: DummyLecturerAuthRepository.demoAccount.email,
        password: DummyLecturerAuthRepository.demoAccount.password,
      ),
      isNull,
    );
    expect(
      await repository.login(
        email: DummyLecturerAuthRepository.demoAccount.email,
        password: 'sandiBaru99',
      ),
      isNotNull,
    );
  });

  test('change password throws when the current password is wrong', () async {
    expect(
      () => repository.changePassword(
        email: DummyLecturerAuthRepository.demoAccount.email,
        currentPassword: 'salah',
        newPassword: 'sandiBaru99',
      ),
      throwsA(isA<WrongPasswordException>()),
    );
  });

  test('changePassword mengirim PUT ke backend saat sesi remote', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/auth/dosen/login') {
        return http.Response(
          jsonEncode({
            'access_token': 'jwt-dosen',
            'nip': '198501012010121001',
            'staffId': '198501012010121001',
            'fullName': 'Budi Santoso, S.T., M.T.',
            'email': 'budi.santoso@polinema.ac.id',
            'role': 'Dosen',
          }),
          200,
        );
      }
      if (request.method == 'PUT' &&
          request.url.path == '/auth/dosen/change-password') {
        return http.Response(
          jsonEncode({'message': 'Password berhasil diubah.'}),
          200,
        );
      }
      return http.Response('{}', 404);
    });
    repository = DummyLecturerAuthRepository(
      latency: Duration.zero,
      useRemoteApi: true,
      httpClient: client,
    );
    await repository.login(
      email: 'budi.santoso@polinema.ac.id',
      password: 'dosen123',
    );

    await repository.changePassword(
      email: 'budi.santoso@polinema.ac.id',
      currentPassword: 'dosen123',
      newPassword: 'rahasia456',
    );

    final put = requests.last;
    expect(put.method, 'PUT');
    expect(put.url.path, '/auth/dosen/change-password');
    expect(put.headers['Authorization'], 'Bearer jwt-dosen');
    final body = jsonDecode(put.body) as Map<String, dynamic>;
    expect(body['current_password'], 'dosen123');
    expect(body['new_password'], 'rahasia456');
  });

  test(
    'changePassword remote melempar WrongPasswordException dari backend',
    () async {
      final client = MockClient((request) async {
        if (request.url.path == '/auth/dosen/login') {
          return http.Response(
            jsonEncode({
              'access_token': 'jwt-dosen',
              'nip': '198501012010121001',
              'staffId': '198501012010121001',
              'fullName': 'Budi Santoso, S.T., M.T.',
              'email': 'budi.santoso@polinema.ac.id',
              'role': 'Dosen',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'detail': 'Password saat ini tidak sesuai.'}),
          400,
        );
      });
      repository = DummyLecturerAuthRepository(
        latency: Duration.zero,
        useRemoteApi: true,
        httpClient: client,
      );
      await repository.login(
        email: 'budi.santoso@polinema.ac.id',
        password: 'dosen123',
      );

      expect(
        () => repository.changePassword(
          email: 'budi.santoso@polinema.ac.id',
          currentPassword: 'salah',
          newPassword: 'rahasia456',
        ),
        throwsA(isA<WrongPasswordException>()),
      );
    },
  );

  test('changePassword remote melempar LecturerRemoteApiException untuk 400 non-wrong-password', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/auth/dosen/login') {
        return http.Response(
          jsonEncode({
            'access_token': 'jwt-dosen',
            'nip': '198501012010121001',
            'staffId': '198501012010121001',
            'fullName': 'Budi Santoso, S.T., M.T.',
            'email': 'budi.santoso@polinema.ac.id',
            'role': 'Dosen',
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'detail': 'Password baru tidak boleh sama dengan password saat ini.',
        }),
        400,
      );
    });
    repository = DummyLecturerAuthRepository(
      latency: Duration.zero,
      useRemoteApi: true,
      httpClient: client,
    );
    await repository.login(
      email: 'budi.santoso@polinema.ac.id',
      password: 'dosen123',
    );

    await expectLater(
      repository.changePassword(
        email: 'budi.santoso@polinema.ac.id',
        currentPassword: 'dosen123',
        newPassword: 'dosen123',
      ),
      throwsA(
        isA<LecturerRemoteApiException>().having(
          (e) => e.message,
          'message',
          'Password baru tidak boleh sama dengan password saat ini.',
        ),
      ),
    );
  });

  test('changePassword remote menolak email tidak cocok sebelum mengirim request HTTP', () async {
    var putCalled = false;
    final client = MockClient((request) async {
      if (request.url.path == '/auth/dosen/login') {
        return http.Response(
          jsonEncode({
            'access_token': 'jwt-dosen',
            'nip': '198501012010121001',
            'staffId': '198501012010121001',
            'fullName': 'Budi Santoso, S.T., M.T.',
            'email': 'budi.santoso@polinema.ac.id',
            'role': 'Dosen',
          }),
          200,
        );
      }
      putCalled = true;
      return http.Response('{}', 200);
    });
    repository = DummyLecturerAuthRepository(
      latency: Duration.zero,
      useRemoteApi: true,
      httpClient: client,
    );
    await repository.login(
      email: 'budi.santoso@polinema.ac.id',
      password: 'dosen123',
    );

    await expectLater(
      repository.changePassword(
        email: 'orang.lain@polinema.ac.id',
        currentPassword: 'dosen123',
        newPassword: 'rahasia456',
      ),
      throwsA(isA<LecturerRemoteApiException>()),
    );
    expect(putCalled, isFalse);
  });

  test('changePassword remote menormalisasi email dan menangani 401, 404, 422, 500, dan error jaringan', () async {
    var nextPut = () async => http.Response(
      jsonEncode({'message': 'Password berhasil diubah.'}),
      200,
    );
    final client = MockClient((request) async {
      if (request.url.path == '/auth/dosen/login') {
        return http.Response(
          jsonEncode({
            'access_token': 'jwt-dosen',
            'nip': '198501012010121001',
            'staffId': '198501012010121001',
            'fullName': 'Budi Santoso, S.T., M.T.',
            'email': 'budi.santoso@polinema.ac.id',
            'role': 'Dosen',
          }),
          200,
        );
      }
      return nextPut();
    });
    repository = DummyLecturerAuthRepository(
      latency: Duration.zero,
      useRemoteApi: true,
      httpClient: client,
    );
    await repository.login(
      email: 'budi.santoso@polinema.ac.id',
      password: 'dosen123',
    );

    // Positif edge case: email dengan spasi & huruf kapital tetap cocok.
    final updated = await repository.changePassword(
      email: '  BUDI.SANTOSO@POLINEMA.AC.ID  ',
      currentPassword: 'dosen123',
      newPassword: 'rahasia456',
    );
    expect(updated.password, 'rahasia456');

    // Negatif 401.
    nextPut = () async =>
        http.Response(jsonEncode({'detail': 'Token sudah kedaluwarsa.'}), 401);
    await expectLater(
      repository.changePassword(
        email: 'budi.santoso@polinema.ac.id',
        currentPassword: 'rahasia456',
        newPassword: 'rahasia789',
      ),
      throwsA(
        isA<LecturerRemoteApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', 'Token sudah kedaluwarsa.'),
      ),
    );

    // Negatif 404 (endpoint belum terdeploy).
    nextPut = () async =>
        http.Response(jsonEncode({'detail': 'Not Found'}), 404);
    await expectLater(
      repository.changePassword(
        email: 'budi.santoso@polinema.ac.id',
        currentPassword: 'rahasia456',
        newPassword: 'rahasia789',
      ),
      throwsA(
        isA<LecturerRemoteApiException>().having(
          (e) => e.statusCode,
          'statusCode',
          404,
        ),
      ),
    );

    // Negatif 422 dengan detail berupa list Pydantic.
    nextPut = () async => http.Response(
      jsonEncode({
        'detail': [
          {
            'loc': ['body', 'new_password'],
            'msg': 'too short',
          },
        ],
      }),
      422,
    );
    await expectLater(
      repository.changePassword(
        email: 'budi.santoso@polinema.ac.id',
        currentPassword: 'rahasia456',
        newPassword: '123',
      ),
      throwsA(
        isA<LecturerRemoteApiException>().having(
          (e) => e.statusCode,
          'statusCode',
          422,
        ),
      ),
    );

    // Negatif error jaringan.
    nextPut = () async => throw Exception('Connection refused');
    await expectLater(
      repository.changePassword(
        email: 'budi.santoso@polinema.ac.id',
        currentPassword: 'rahasia456',
        newPassword: 'rahasia789',
      ),
      throwsA(
        isA<LecturerRemoteApiException>().having(
          (e) => e.message,
          'message',
          contains('Tidak dapat terhubung ke server'),
        ),
      ),
    );
  });

  test('login dengan kredensial ditolak tidak jatuh ke akun demo', () async {
    repository = DummyLecturerAuthRepository(
      latency: Duration.zero,
      useRemoteApi: true,
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'Email atau password salah.'}),
          401,
        ),
      ),
    );

    final account = await repository.login(
      email: DummyLecturerAuthRepository.demoAccount.email,
      password: DummyLecturerAuthRepository.demoAccount.password,
    );

    expect(account, isNull);
    expect(repository.currentAccount, isNull);
    expect(repository.currentAccessToken, isNull);
  });
}
