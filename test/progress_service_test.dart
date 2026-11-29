import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:retroquiz/models/world.dart';
import 'package:retroquiz/services/progress_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseClient client;
  late SupabaseProgressService service;
  final stored = <String, Map<String, dynamic>>{};
  bool offline = false;
  int writes = 0;
  const userId = '00000000-0000-0000-0000-000000000001';

  setUp(() async {
    stored.clear();
    offline = false;
    writes = 0;
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        if (offline) throw const SocketException('Sin conexión');
        if (request.url.path.endsWith('/token')) {
          return http.Response(
            jsonEncode({
              'access_token': 'test-token',
              'refresh_token': 'test-refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': userId,
                'app_metadata': {},
                'user_metadata': {},
                'aud': 'authenticated',
                'created_at': '2026-01-01T00:00:00Z',
              },
            }),
            200,
            request: request,
          );
        }
        if (request.url.path.endsWith('/rpc/complete_world')) {
          expect(request.method, 'POST');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body.keys.toSet(), {'p_world_id', 'p_score'});
          final worldId = body['p_world_id'] as String;
          final score = body['p_score'] as int;
          // Simula ON CONFLICT/GREATEST para verificar el contrato HTTP.
          final previous = stored[worldId]?['best_score'] as int?;
          final best = previous ?? 0;
          final row = stored[worldId] = {
            'user_id': userId,
            'world_id': worldId,
            'best_score': score > best ? score : best,
            'completed': true,
          };
          writes++;
          return http.Response(
            jsonEncode({...row, 'previous_best_score': previous}),
            200,
            request: request,
          );
        }
        expect(request.url.path, '/rest/v1/world_progress');
        expect(request.url.queryParameters['user_id'], 'eq.$userId');
        expect(request.url.queryParameters.containsKey('world_id'), isFalse);
        return http.Response(
          jsonEncode(stored.values.toList()),
          200,
          request: request,
        );
      }),
    );
    await client.auth.signInWithPassword(
      email: 'test@example.com',
      password: 'test',
    );
    service = SupabaseProgressService(client);
  });

  tearDown(() async => client.dispose());

  test('Guarda usuario, mundo, puntuación y estado completado', () async {
    final update = await service.saveProgress(
      world: volcanicWorld,
      userId: userId,
      score: 600,
    );
    final progress = update.progress;
    expect(update.previousBestScore, isNull);
    expect(progress.userId, userId);
    expect(progress.worldId, 'volcanic');
    expect(progress.bestScore, 600);
    expect(progress.completed, isTrue);
    expect(writes, 1);
  });

  test('Conserva el máximo y recupera desde otro servicio', () async {
    for (final score in [800, 200, 1000, 0]) {
      await service.saveProgress(
        world: volcanicWorld,
        userId: userId,
        score: score,
      );
    }
    final reopened = SupabaseProgressService(client);
    expect(
      (await reopened.loadProgress()).byWorld['volcanic']!.bestScore,
      1000,
    );
    expect(writes, 4);
  });

  test('Sin partida completada devuelve un mapa vacio', () async {
    expect((await service.loadProgress()).byWorld, isEmpty);
  });

  test('No guarda si la sesión pertenece a otro usuario', () async {
    await expectLater(
      service.saveProgress(world: volcanicWorld, userId: 'otro', score: 100),
      throwsStateError,
    );
    expect(writes, 0);
  });

  test('Rechaza puntuaciones inválidas', () async {
    for (final score in [-100, 50, 1100]) {
      await expectLater(
        service.saveProgress(
          world: volcanicWorld,
          userId: userId,
          score: score,
        ),
        throwsArgumentError,
      );
    }
    expect(writes, 0);
  });

  test(
    'Recupera ambos mundos en una consulta y devuelve el record previo',
    () async {
      await service.saveProgress(
        world: volcanicWorld,
        userId: userId,
        score: 800,
      );
      final rainbow = worlds[1];
      await service.saveProgress(world: rainbow, userId: userId, score: 700);
      final update = await service.saveProgress(
        world: rainbow,
        userId: userId,
        score: 500,
      );
      expect(update.previousBestScore, 700);
      expect(update.progress.bestScore, 700);
      final progress = await service.loadProgress();
      expect(progress.byWorld.keys.toSet(), {'volcanic', 'rainbow'});
      expect(progress.totalScore, 1500);
    },
  );

  test('Agrupa dos guardados simultaneos del mismo resultado', () async {
    await Future.wait([
      for (var i = 0; i < 2; i++)
        service.saveProgress(world: volcanicWorld, userId: userId, score: 800),
    ]);
    expect(writes, 1);
  });

  test('Envía los IDs de Glacial y Selva y recupera sus récords', () async {
    for (final (world, id, score) in [
      (worlds[2], 'glacial', 800),
      (worlds[3], 'cosmic', 900),
    ]) {
      final update = await service.saveProgress(
        world: world,
        userId: userId,
        score: score,
      );
      expect(update.progress.worldId, id);
      expect(update.progress.bestScore, score);
      expect(update.previousBestScore, isNull);
    }
    final reopened = SupabaseProgressService(client);
    final progress = await reopened.loadProgress();
    expect(progress.byWorld.map((id, row) => MapEntry(id, row.bestScore)), {
      'glacial': 800,
      'cosmic': 900,
    });
    expect(progress.totalScore, 1700);
  });

  test('Guarda y recarga Neón y Núcleo con máximos independientes', () async {
    final neon = worlds[4];
    final core = worlds.last;
    for (final (world, id, score) in [
      (neon, 'neon', 1000),
      (core, 'core', 2000),
    ]) {
      final result = await service.saveProgress(
        world: world,
        userId: userId,
        score: score,
      );
      expect(result.progress.worldId, id);
      expect(stored[id]?['best_score'], score);
    }
    final repeat = await service.saveProgress(
      world: core,
      userId: userId,
      score: 1000,
    );
    expect(repeat.previousBestScore, 2000);
    expect(repeat.progress.bestScore, 2000);
    final reloaded = await SupabaseProgressService(client).loadProgress();
    expect(reloaded.byWorld.keys.toSet(), {'neon', 'core'});
    expect(reloaded.totalScore, 3000);
    expect(reloaded.isAdventureCompleted, isTrue);
  });

  test('Rechaza un mundo sin cuestionario antes de llamar a la RPC', () async {
    final unavailable = World(
      id: 'test',
      order: 7,
      name: 'Mundo sin cuestionario',
      icon: volcanicWorld.icon,
      questionCount: 10,
      requiredPoints: 0,
    );
    await expectLater(
      service.saveProgress(world: unavailable, userId: userId, score: 1000),
      throwsArgumentError,
    );
    expect(writes, 0);
  });

  test('Rechaza resultados fuera del máximo de Neón y Núcleo', () async {
    for (final world in worlds.skip(4)) {
      await expectLater(
        service.saveProgress(
          world: world,
          userId: userId,
          score: world.maxScore + 100,
        ),
        throwsArgumentError,
      );
    }
    expect(writes, 0);
  });

  test('Propaga errores de conexión para permitir reintentar', () async {
    offline = true;
    await expectLater(service.loadProgress(), throwsA(isA<SocketException>()));
    await expectLater(
      service.saveProgress(world: volcanicWorld, userId: userId, score: 600),
      throwsA(isA<SocketException>()),
    );
    offline = false;
    expect(
      (await service.saveProgress(
        world: volcanicWorld,
        userId: userId,
        score: 600,
      )).progress.bestScore,
      600,
    );
  });
}
