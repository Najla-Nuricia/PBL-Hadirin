import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/data/dosen/dummy_lecturer_auth_repository.dart';
import 'package:mobile/data/dosen/lecturer_account.dart';

void main() {
  const draft = LecturerRegistrationDraft(
    fullName: 'Dra. Siti Rahmawati, M.Pd.',
    staffId: '1987012020150420',
    email: 'siti.rahmawati@univ.ac.id',
    password: 'rahasia123',
  );

  late DummyLecturerAuthRepository repository;

  setUp(() {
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

  test('registers a new account that can then log in', () async {
    expect(await repository.isEmailRegistered(draft.email), isFalse);

    final account = await repository.register(draft);

    expect(account.fullName, draft.fullName);
    expect(account.staffId, draft.staffId);
    expect(account.role, 'Dosen');
    expect(await repository.isEmailRegistered(draft.email), isTrue);
    expect(
      (await repository.login(
        email: draft.email,
        password: draft.password,
      ))?.fullName,
      draft.fullName,
    );
  });

  test('refuses to register the same email twice', () async {
    await repository.register(draft);

    expect(
      () => repository.register(draft),
      throwsA(isA<EmailAlreadyRegisteredException>()),
    );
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

  group('remote registration API', () {
    test('checks email availability and registers lecturer on backend', () async {
      final calls = <String>[];
      final remoteRepo = DummyLecturerAuthRepository(
        useRemoteApi: true,
        httpClient: MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.url.path == '/auth/dosen/check-email') {
            expect(request.url.queryParameters['email'], draft.email);
            return http.Response(
              jsonEncode({'email': draft.email, 'registered': false}),
              200,
              headers: {'Content-Type': 'application/json'},
            );
          }
          if (request.url.path == '/auth/dosen/register') {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            expect(payload['nip'], draft.staffId);
            expect(payload['nama'], draft.fullName);
            expect(payload['email'], draft.email);
            expect(payload['password'], draft.password);
            return http.Response(
              jsonEncode({
                'nip': draft.staffId,
                'staffId': draft.staffId,
                'fullName': draft.fullName,
                'email': draft.email,
                'phoneNumber': '',
                'role': 'Dosen',
                'message': 'Registrasi dosen berhasil.',
              }),
              201,
              headers: {'Content-Type': 'application/json'},
            );
          }
          return http.Response('Not found', 404);
        }),
      );

      expect(await remoteRepo.isEmailRegistered(draft.email), isFalse);
      final account = await remoteRepo.register(draft);
      expect(account.staffId, draft.staffId);
      expect(account.email, draft.email);
      expect(calls, [
        'GET /auth/dosen/check-email',
        'POST /auth/dosen/register',
      ]);
    });

    test('surfaces conflict and connection failures instead of faking success', () async {
      final conflictRepo = DummyLecturerAuthRepository(
        useRemoteApi: true,
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({'detail': "Dosen dengan NIP '1987012020150420' sudah terdaftar."}),
            409,
            headers: {'Content-Type': 'application/json'},
          );
        }),
      );

      expect(
        () => conflictRepo.register(draft),
        throwsA(isA<LecturerRemoteApiException>()),
      );

      final offlineRepo = DummyLecturerAuthRepository(
        useRemoteApi: true,
        httpClient: MockClient((_) async {
          throw Exception('network down');
        }),
      );

      expect(
        () => offlineRepo.register(draft),
        throwsA(isA<LecturerRemoteApiException>()),
      );
    });
  });
}
