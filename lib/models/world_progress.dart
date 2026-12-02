import 'world.dart';

class WorldProgress {
  const WorldProgress({
    required this.userId,
    required this.worldId,
    required this.bestScore,
    required this.completed,
  });

  final String userId;
  final String worldId;
  final int bestScore;
  final bool completed;

  factory WorldProgress.fromJson(Map<String, dynamic> json) {
    return WorldProgress(
      userId: json['user_id'] as String,
      worldId: json['world_id'] as String,
      bestScore: json['best_score'] as int,
      completed: json['completed'] as bool,
    );
  }
}

class PlayerProgress {
  PlayerProgress(Iterable<WorldProgress> records)
    : byWorld = Map.unmodifiable({
        for (final record in records) record.worldId: record,
      });

  final Map<String, WorldProgress> byWorld;

  bool get isAdventureCompleted => byWorld[worlds.last.id]?.completed == true;

  int get totalScore =>
      byWorld.values.fold(0, (sum, record) => sum + record.bestScore);

  int pointsUntil(World world) => totalScore >= world.requiredPoints
      ? 0
      : world.requiredPoints - totalScore;

  bool previousWorldCompleted(World world) =>
      world.order == 1 ||
      byWorld[worlds[world.order - 2].id]?.completed == true;

  bool isUnlocked(World world) =>
      previousWorldCompleted(world) && pointsUntil(world) == 0;

  ReviewAccess? reviewAccess(World world, String? userId) {
    final record = byWorld[world.id];
    if (userId == null ||
        !world.isPlayable ||
        !isUnlocked(world) ||
        record?.completed != true ||
        record?.userId != userId) {
      return null;
    }
    return ReviewAccess._(world, userId);
  }
}

class ReviewAccess {
  const ReviewAccess._(this.world, this.userId);

  final World world;
  final String userId;
}

class ProgressUpdate {
  const ProgressUpdate({required this.progress, this.previousBestScore});

  final WorldProgress progress;
  final int? previousBestScore;
}
