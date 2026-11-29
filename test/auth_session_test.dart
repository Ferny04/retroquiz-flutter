import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:retroquiz/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'password_recovery_service_test.dart' show MemoryPkceStorage;

class MemorySessionStorage extends EmptyLocalStorage {
  String? session;

  @override
  Future<bool> hasAccessToken() async => session != null;

  @override
  Future<String?> accessToken() async => session;

  @override
  Future<void> persistSession(String value) async => session = value;

  @override
  Future<void> removePersistedSession() async => session = null;
}

Map<String, dynamic> sessionJson({bool expired = false}) {
  String segment(Map<String, Object> data) =>
      base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');
  final expiry = DateTime.now().add(Duration(hours: expired ? -1 : 1));
  final payload = segment({'exp': expiry.millisecondsSinceEpoch ~/ 1000});
  return {
    'access_token': '${segment({'alg': 'HS256'})}.$payload.test',
    'refresh_token': expired ? 'expired-refresh' : 'active-refresh',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {'id': 'jugador', 'aud': 'authenticated'},
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemorySessionStorage storage;
  Supabase? sdk;

  setUp(() => storage = MemorySessionStorage());
  tearDown(() async {
    await sdk?.dispose();
    sdk = null;
  });

  Future<SupabaseAuthService> initialize(
    Future<http.Response> Function(http.Request) respond, {
    bool autoRefresh = false,
  }) async {
    final instance = await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-key',
      debug: false,
      authOptions: FlutterAuthClientOptions(
        detectSessionInUri: false,
        autoRefreshToken: autoRefresh,
        localStorage: storage,
        pkceAsyncStorage: MemoryPkceStorage(),
      ),
      httpClient: MockClient(respond),
    );
    sdk = instance;
    return SupabaseAuthService(instance.client);
  }

  test(
    'Reutiliza la sesión vigente cargada desde el almacenamiento del SDK',
    () async {
      storage.session = jsonEncode(sessionJson());
      final service = await initialize(
        (_) async => fail('Solicitud inesperada'),
      );
      expect(await service.resumeSession(), isTrue);
      expect(service.client.auth.currentUser?.id, 'jugador');
    },
  );

  test(
    'Al entrar comparte la renovación de una sesión restaurada y vencida',
    () async {
      storage.session = jsonEncode(sessionJson(expired: true));
      var refreshes = 0;
      final requesting = Completer<void>();
      final response = Completer<http.Response>();
      final service = await initialize((request) async {
        refreshes++;
        expect(request.url.path, '/auth/v1/token');
        expect(request.url.queryParameters['grant_type'], 'refresh_token');
        expect(jsonDecode(request.body), {'refresh_token': 'expired-refresh'});
        requesting.complete();
        return response.future;
      }, autoRefresh: true);

      await requesting.future;
      final resumed = service.resumeSession();
      response.complete(http.Response(jsonEncode(sessionJson()), 200));
      expect(await resumed, isTrue);
      expect(
        service.client.auth.currentSession?.refreshToken,
        'active-refresh',
      );
      expect(refreshes, 1);
    },
  );

  test(
    'Una sesión vencida con renovación rechazada no permite entrar',
    () async {
      storage.session = jsonEncode(sessionJson(expired: true));
      var refreshes = 0;
      final service = await initialize((request) async {
        refreshes++;
        expect(request.url.queryParameters['grant_type'], 'refresh_token');
        return http.Response(
          jsonEncode({'code': 'refresh_token_not_found', 'msg': 'Vencido'}),
          400,
        );
      }, autoRefresh: true);
      expect(await service.resumeSession(), isFalse);
      expect(refreshes, 1);
      expect(service.client.auth.currentSession, isNull);
      expect(storage.session, isNull);
    },
  );

  test(
    'Cerrar sesión elimina la sesión guardada antes de otro arranque',
    () async {
      storage.session = jsonEncode(sessionJson());
      var logoutCalls = 0;
      final service = await initialize((request) async {
        logoutCalls++;
        expect(request.url.path, '/auth/v1/logout');
        expect(request.url.queryParameters['scope'], 'local');
        return http.Response('', 204);
      });
      expect(await service.resumeSession(), isTrue);
      // Deja terminar la lectura de arranque antes de simular un toque en el mapa.
      await Future<void>.delayed(Duration.zero);
      await service.signOut();
      expect(logoutCalls, 1);
      expect(storage.session, isNull);
      expect(await service.resumeSession(), isFalse);

      await sdk!.dispose();
      sdk = null;
      final restarted = await initialize(
        (_) async => fail('Solicitud inesperada'),
      );
      expect(await restarted.resumeSession(), isFalse);
    },
  );
}
