import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:retroquiz/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MemoryPkceStorage implements GotrueAsyncStorage {
  final values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    values.remove(key);
  }
}

void main() {
  const baseUrl = 'https://example.supabase.co';
  const recoveryToken = 'recovery-token-for-tests';
  const user = {
    'id': '00000000-0000-0000-0000-000000000001',
    'app_metadata': {},
    'user_metadata': {},
    'aud': 'authenticated',
    'created_at': '2026-01-01T00:00:00Z',
  };
  const session = {
    'access_token': recoveryToken,
    'refresh_token': 'test-refresh-token',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': user,
  };
  late SupabaseClient appClient;
  late MemoryPkceStorage memory;
  late PasswordRecoveryPkceStorage storage;
  late GoTrueClient recoveryClient;
  late SupabaseAuthService service;
  late List<String> calls;
  late bool rateLimited;
  late bool logoutFailed;
  late String? verifierUsed;

  void createRecoveryClient() {
    storage = PasswordRecoveryPkceStorage(memory);
    recoveryClient = GoTrueClient(
      url: '$baseUrl/auth/v1',
      headers: {'apikey': 'test-publishable-key'},
      autoRefreshToken: false,
      asyncStorage: storage,
      httpClient: MockClient((request) async {
        http.Response response(Object data, [int status = 200]) =>
            http.Response(jsonEncode(data), status, request: request);
        calls.add(request.url.pathSegments.last);
        switch (request.url.path) {
          case '/auth/v1/recover':
            expect(request.method, 'POST');
            expect(request.headers['apikey'], 'test-publishable-key');
            expect(
              request.url.queryParameters['redirect_to'],
              passwordRecoveryRedirect,
            );
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['email'], 'jugador@example.com');
            expect(body['code_challenge_method'], 's256');
            expect(body['code_challenge'], isNotEmpty);
            if (rateLimited) {
              return response({
                'code': 'over_email_send_rate_limit',
                'msg': 'límite',
              }, 429);
            }
            return response({});
          case '/auth/v1/token':
            expect(request.method, 'POST');
            expect(request.url.queryParameters['grant_type'], 'pkce');
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['auth_code'] != 'valid') {
              return response({'code': 'otp_expired', 'msg': 'vencido'}, 400);
            }
            verifierUsed = body['code_verifier'] as String;
            return response(session);
          case '/auth/v1/user':
            expect(request.method, 'PUT');
            expect(request.headers['authorization'], 'Bearer $recoveryToken');
            expect(jsonDecode(request.body), {'password': 'Renovada4!'});
            return response(user);
          case '/auth/v1/logout':
            expect(request.method, 'POST');
            expect(request.url.queryParameters['scope'], 'local');
            expect(request.headers['authorization'], 'Bearer $recoveryToken');
            if (logoutFailed) return response({'msg': 'offline'}, 503);
            return http.Response('', 204, request: request);
          default:
            throw StateError('Ruta HTTP inesperada: ${request.url.path}');
        }
      }),
    );
    service = SupabaseAuthService(
      appClient,
      recoveryAuth: recoveryClient,
      recoveryStorage: storage,
    );
  }

  setUp(() {
    appClient = SupabaseClient(
      baseUrl,
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/auth/v1/token');
        return http.Response(
          jsonEncode({...session, 'access_token': 'login-token'}),
          200,
        );
      }),
    );
    memory = MemoryPkceStorage();
    calls = [];
    rateLimited = false;
    logoutFailed = false;
    verifierUsed = null;
    createRecoveryClient();
  });

  tearDown(() async {
    recoveryClient.dispose();
    await appClient.dispose();
  });

  test(
    'Canjea tras recrear el cliente, actualiza y cierra solo recuperación',
    () async {
      await service.signIn(email: 'jugador@example.com', password: 'anterior');
      await service.requestPasswordRecovery('jugador@example.com');
      final verifier = memory.values.values.single.split('/').first;
      recoveryClient.dispose();
      createRecoveryClient();
      final event = recoveryClient.onAuthStateChange.firstWhere(
        (state) => state.event == AuthChangeEvent.passwordRecovery,
      );
      final link = Uri.parse('$passwordRecoveryRedirect?code=valid');
      expect(await service.openPasswordRecoveryLink(link), isTrue);
      expect((await event).session?.accessToken, recoveryToken);
      expect(service.hasPasswordRecoverySession, isTrue);
      expect(verifierUsed, verifier);
      expect(memory.values, isEmpty);

      await service.updatePassword('Renovada4!');
      expect(service.hasPasswordRecoverySession, isFalse);
      expect(recoveryClient.currentSession, isNull);
      expect(appClient.auth.currentSession?.accessToken, 'login-token');
      await expectLater(
        service.openPasswordRecoveryLink(link),
        throwsA(isA<AuthException>()),
      );
      expect(calls, ['recover', 'token', 'user', 'logout']);
    },
  );

  test(
    'Rechazo por frecuencia conserva el verificador del correo anterior',
    () async {
      await service.requestPasswordRecovery('jugador@example.com');
      final previous = memory.values.values.single;
      rateLimited = true;
      await expectLater(
        service.requestPasswordRecovery('jugador@example.com'),
        throwsA(
          isA<AuthException>().having(
            (error) => error.statusCode,
            'HTTP',
            '429',
          ),
        ),
      );
      expect(memory.values.values.single, previous);
      expect(
        await service.openPasswordRecoveryLink(
          Uri.parse('$passwordRecoveryRedirect?code=valid'),
        ),
        isTrue,
      );
      expect(verifierUsed, previous.split('/').first);
    },
  );

  test(
    'Ignora otras rutas y rechaza enlaces incompletos, vencidos o sin PKCE',
    () async {
      expect(
        await service.openPasswordRecoveryLink(
          Uri.parse('https://example.org/auth/recuperar?code=valid'),
        ),
        isFalse,
      );
      for (final suffix in [
        '',
        '?error_code=otp_expired',
        '?code=a&code=b',
        '#access_token=aviso',
      ]) {
        await expectLater(
          service.openPasswordRecoveryLink(
            Uri.parse('$passwordRecoveryRedirect$suffix'),
          ),
          throwsA(isA<InvalidPasswordRecovery>()),
        );
      }
      final spentLink = Uri.parse('$passwordRecoveryRedirect?code=used');
      await expectLater(
        service.openPasswordRecoveryLink(spentLink),
        throwsA(isA<AuthException>()),
      );
      expect(calls, isEmpty);
      await service.requestPasswordRecovery('jugador@example.com');
      await expectLater(
        service.openPasswordRecoveryLink(spentLink),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        service.updatePassword('Renovada4!'),
        throwsA(isA<InvalidPasswordRecovery>()),
      );
      expect(service.hasPasswordRecoverySession, isFalse);
      expect(calls, ['recover', 'token']);
    },
  );

  test('Una sesión normal no autoriza updateUser y el cierre local tolera error remoto', () async {
    await service.signIn(email: 'jugador@example.com', password: 'anterior');
    await expectLater(
      service.updatePassword('Renovada4!'),
      throwsA(isA<InvalidPasswordRecovery>()),
    );
    expect(calls, isEmpty);
    await service.requestPasswordRecovery('jugador@example.com');
    await service.openPasswordRecoveryLink(
      Uri.parse('$passwordRecoveryRedirect?code=valid'),
    );
    logoutFailed = true;
    await service.updatePassword('Renovada4!');
    expect(recoveryClient.currentSession, isNull);
    expect(service.hasPasswordRecoverySession, isFalse);
    expect(calls, ['recover', 'token', 'user', 'logout']);
  });
}
