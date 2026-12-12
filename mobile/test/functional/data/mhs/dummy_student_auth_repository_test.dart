import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/auth/secure_auth_session_store.dart';
import 'package:mobile/data/mhs/dummy_student_auth_repository.dart';
import 'package:mobile/data/mhs/student_account.dart';

void main() {
  const draft = StudentRegistrationDraft(
    fullName: 'Joni Mahasiswa',
    nim: '2341720099',
    className: '3F-TI',
    password: 'rahasia123',
  );

  late DummyStudentAuthRepository repository;

  setUp(() async {
    MemoryAuthSessionStore.clearAll();
    repository = DummyStudentAuthRepository(latency: Duration.zero);
  });

  test('logs in the seeded demo account', () async {
    final account = await repository.login(
      nim: DummyStudentAuthRepository.demoAccount.nim,
      password: DummyStudentAuthRepository.demoAccount.password,
    );

    expect(account?.nim, DummyStudentAuthRepository.demoAccount.nim);
    expect(repository.currentAccount?.nim, account?.nim);
  });

  test('tracks the authenticated account and clears it on logout', () async {
    final nim = DummyStudentAuthRepository.demoAccount.nim;
    await repository.login(
      nim: nim,
      password: DummyStudentAuthRepository.demoAccount.password,
    );

    expect(repository.currentAccount?.nim, nim);

    await repository.logout();

    expect(repository.currentAccount, isNull);
  });

  test('restores a saved session after creating a new repository', () async {
    final nim = DummyStudentAuthRepository.demoAccount.nim;
    await repository.login(
      nim: nim,
      password: DummyStudentAuthRepository.demoAccount.password,
    );
    final restartedRepository = DummyStudentAuthRepository(
      latency: Duration.zero,
    );

    await restartedRepository.restoreSession();

    expect(restartedRepository.currentAccount?.nim, nim);
    expect(await MemoryAuthSessionStore().readActiveRole(), 'student');
  });

  test('rejects an unknown NIM or a wrong password', () async {
    expect(
      await repository.login(nim: '0000000000', password: 'mahasiswa123'),
      isNull,
    );
    expect(
      await repository.login(
        nim: DummyStudentAuthRepository.demoAccount.nim,
        password: 'salah',
      ),
      isNull,
    );
  });

  test('changes the password after verifying the current password', () async {
    final nim = DummyStudentAuthRepository.demoAccount.nim;
    final currentPassword = DummyStudentAuthRepository.demoAccount.password;

    expect(
      await repository.changePassword(
        nim: nim,
        currentPassword: 'wrong-password',
        newPassword: 'password-baru',
      ),
      isFalse,
    );
    expect(
      await repository.changePassword(
        nim: nim,
        currentPassword: currentPassword,
        newPassword: 'password-baru',
      ),
      isTrue,
    );
    expect(await repository.login(nim: nim, password: currentPassword), isNull);
    expect(
      (await repository.login(nim: nim, password: 'password-baru'))?.nim,
      nim,
    );
  });

  test('registers a new account that can then log in', () async {
    expect(await repository.isNimRegistered(draft.nim), isFalse);

    final account = await repository.register(
      draft,
      facePhotoPaths: const ['depan.jpg', 'kiri.jpg'],
    );

    expect(account.facePhotoPaths, ['depan.jpg', 'kiri.jpg']);
    expect(await repository.isNimRegistered(draft.nim), isTrue);
    expect(
      (await repository.login(
        nim: draft.nim,
        password: draft.password,
      ))?.fullName,
      draft.fullName,
    );
  });

  test('refuses to register the same NIM twice', () async {
    await repository.register(draft, facePhotoPaths: const []);

    expect(
      () => repository.register(draft, facePhotoPaths: const []),
      throwsA(isA<NimAlreadyRegisteredException>()),
    );
  });

  group('remote changePassword', () {
    Future<DummyStudentAuthRepository> loggedInRemoteRepo(
      Future<http.Response> Function(http.Request request) onChangePassword,
    ) async {
      final repo = DummyStudentAuthRepository(
        latency: Duration.zero,
        useRemoteApi: true,
        httpClient: MockClient((request) async {
          if (request.url.path == '/auth/login') {
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-mhs',
                'user': {
                  'nim': '2341720001',
                  'fullName': 'Mahasiswa Uji',
                  'className': 'TI-3A',
                },
              }),
              200,
            );
          }
          if (request.method == 'PUT' &&
              request.url.path == '/auth/change-password') {
            return onChangePassword(request);
          }
          return http.Response('{}', 404);
        }),
      );
      await repo.login(nim: '2341720001', password: 'oldpassword123');
      return repo;
    }

    test('mengirim PUT /auth/change-password dengan Bearer token', () async {
      late http.Request captured;
      final repo = await loggedInRemoteRepo((request) async {
        captured = request;
        return http.Response(
          jsonEncode({'message': 'Password berhasil diubah.'}),
          200,
        );
      });

      final changed = await repo.changePassword(
        nim: '2341720001',
        currentPassword: 'oldpassword123',
        newPassword: 'newpassword123',
      );

      expect(changed, isTrue);
      expect(captured.headers['Authorization'], 'Bearer jwt-mhs');
      expect(jsonDecode(captured.body), {
        'current_password': 'oldpassword123',
        'new_password': 'newpassword123',
        'confirm_password': 'newpassword123',
      });
    });

    test(
      'mengembalikan false saat backend 400 password saat ini salah',
      () async {
        final repo = await loggedInRemoteRepo(
          (_) async => http.Response(
            jsonEncode({'detail': 'Password saat ini tidak sesuai.'}),
            400,
          ),
        );

        final changed = await repo.changePassword(
          nim: '2341720001',
          currentPassword: 'wrongpassword',
          newPassword: 'newpassword123',
        );

        expect(changed, isFalse);
      },
    );

    test('melempar RemoteApiException saat 401 token kedaluwarsa', () async {
      final repo = await loggedInRemoteRepo(
        (_) async => http.Response(
          jsonEncode({'detail': 'Token sudah kedaluwarsa.'}),
          401,
        ),
      );

      await expectLater(
        repo.changePassword(
          nim: '2341720001',
          currentPassword: 'oldpassword123',
          newPassword: 'newpassword123',
        ),
        throwsA(
          isA<RemoteApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'Token sudah kedaluwarsa.'),
        ),
      );
    });

    test('error jaringan pada sesi remote melempar RemoteApiException tanpa fallback lokal', () async {
      final repo = await loggedInRemoteRepo((_) async {
        throw Exception('SocketException');
      });

      await expectLater(
        repo.changePassword(
          nim: '2341720001',
          currentPassword: 'oldpassword123',
          newPassword: 'newpassword123',
        ),
        throwsA(isA<RemoteApiException>()),
      );
    });

    test('respons 400 kosong tidak mengubah password lokal', () async {
      final repo = await loggedInRemoteRepo(
        (_) async => http.Response('', 400),
      );
      final originalPassword = repo.currentAccount!.password;

      await expectLater(
        repo.changePassword(
          nim: '2341720001',
          currentPassword: originalPassword,
          newPassword: 'newpassword123',
        ),
        throwsA(isA<RemoteApiException>()),
      );
      expect(repo.currentAccount!.password, originalPassword);
    });

    test(
      '400 non-wrong-password melempar RemoteApiException dengan detail server',
      () async {
        final repo = await loggedInRemoteRepo(
          (_) async => http.Response(
            jsonEncode({
              'detail':
                  'Password baru tidak boleh sama dengan password saat ini.',
            }),
            400,
          ),
        );

        await expectLater(
          repo.changePassword(
            nim: '2341720001',
            currentPassword: 'oldpassword123',
            newPassword: 'oldpassword123',
          ),
          throwsA(
            isA<RemoteApiException>()
                .having((e) => e.statusCode, 'statusCode', 400)
                .having(
                  (e) => e.message,
                  'message',
                  'Password baru tidak boleh sama dengan password saat ini.',
                ),
          ),
        );
      },
    );

    test('403, 404, 422 (list detail), dan 500 melempar RemoteApiException tanpa fallback lokal', () async {
      final cases = <(int, String, String)>[
        (403, jsonEncode({'detail': 'Akses ditolak.'}), 'Akses ditolak.'),
        (
          404,
          jsonEncode({'detail': 'Akun mahasiswa tidak ditemukan.'}),
          'Akun mahasiswa tidak ditemukan.',
        ),
        (
          422,
          jsonEncode({
            'detail': [
              {
                'loc': ['body', 'new_password'],
                'msg': 'too short',
              },
            ],
          }),
          'Gagal memperbarui kata sandi.',
        ),
        (500, jsonEncode({'detail': 'Server error.'}), 'Server error.'),
      ];
      for (final entry in cases) {
        final repo = await loggedInRemoteRepo(
          (_) async => http.Response(entry.$2, entry.$1),
        );
        final originalPassword = repo.currentAccount!.password;

        await expectLater(
          repo.changePassword(
            nim: '2341720001',
            currentPassword: 'oldpassword123',
            newPassword: 'newpassword123',
          ),
          throwsA(
            isA<RemoteApiException>()
                .having((e) => e.statusCode, 'statusCode', entry.$1)
                .having((e) => e.message, 'message', entry.$3),
          ),
        );
        expect(repo.currentAccount!.password, originalPassword);
      }
    });

    test('NIM tidak dikenal di mode lokal mengembalikan false', () async {
      final changed = await repository.changePassword(
        nim: '9999999999',
        currentPassword: 'password123',
        newPassword: 'newpassword123',
      );
      expect(changed, isFalse);
    });
  });
}
