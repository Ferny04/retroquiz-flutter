import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/world.dart';
import '../models/world_progress.dart';

abstract class ProgressService {
  const ProgressService();

  String? get currentUserId;
  String? get activeUserId => currentUserId;
  Future<PlayerProgress> loadProgress();
  Future<ProgressUpdate> saveProgress({
    required World world,
    required String userId,
    required int score,
  });
}

class UnavailableProgressService extends ProgressService {
  const UnavailableProgressService();

  @override
  String? get currentUserId => null;

  @override
  Future<PlayerProgress> loadProgress() async {
    throw StateError('Supabase no está disponible.');
  }

  @override
  Future<ProgressUpdate> saveProgress({
    required World world,
    required String userId,
    required int score,
  }) async {
    throw StateError('Supabase no está disponible.');
  }
}

class SupabaseProgressService extends ProgressService {
  SupabaseProgressService(this.client);

  final SupabaseClient client;
  final _pendingSaves = <(String, String, int), Future<ProgressUpdate>>{};

  @override
  String? get currentUserId => client.auth.currentUser?.id;

  @override
  String? get activeUserId {
    final session = client.auth.currentSession;
    return session == null || session.isExpired ? null : session.user.id;
  }

  @override
  Future<PlayerProgress> loadProgress() async {
    final userId = currentUserId;
    if (userId == null) throw StateError('Inicia sesión para cargar progreso.');
    final data = await client
        .from('world_progress')
        .select('user_id, world_id, best_score, completed')
        .eq('user_id', userId)
        .timeout(const Duration(seconds: 15));
    if (currentUserId != userId) throw StateError('La sesión cambió.');
    return PlayerProgress(data.map(WorldProgress.fromJson));
  }

  @override
  Future<ProgressUpdate> saveProgress({
    required World world,
    required String userId,
    required int score,
  }) async {
    if (currentUserId == null || currentUserId != userId) {
      throw StateError('La sesión de la partida ya no está disponible.');
    }
    if (!world.isPlayable) throw ArgumentError.value(world.id, 'world');
    if (score < 0 ||
        score > world.maxScore ||
        score % pointsPerCorrectAnswer != 0) {
      throw ArgumentError.value(score, 'score');
    }
    final key = (userId, world.id, score);
    return _pendingSaves.putIfAbsent(
      key,
      () => _saveProgress(world.id, userId, score).whenComplete(() {
        _pendingSaves.remove(key);
      }),
    );
  }

  Future<ProgressUpdate> _saveProgress(
    String worldId,
    String userId,
    int score,
  ) async {
    final data = await client
        .rpc(
          'complete_world',
          params: {'p_world_id': worldId, 'p_score': score},
        )
        .single()
        .timeout(const Duration(seconds: 15));
    final progress = WorldProgress.fromJson(data);
    if (currentUserId != userId || progress.userId != userId) {
      throw StateError('La sesión cambió.');
    }
    return ProgressUpdate(
      progress: progress,
      previousBestScore: data['previous_best_score'] as int?,
    );
  }
}
