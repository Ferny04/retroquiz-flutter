import 'package:flutter_test/flutter_test.dart';
import 'package:retroquiz/models/world.dart';
import 'package:retroquiz/models/world_progress.dart';

WorldProgress record(World world, int score, {bool completed = true}) =>
    WorldProgress(
      userId: 'jugador',
      worldId: world.id,
      bestScore: score,
      completed: completed,
    );

void main() {
  test('El catálogo define seis mundos, 70 preguntas y 7000 puntos', () {
    expect(
      worlds.map((world) => (world.id, world.requiredPoints, world.maxScore)),
      [
        ('volcanic', 0, 1000),
        ('rainbow', 700, 1000),
        ('glacial', 1500, 1000),
        ('cosmic', 2300, 1000),
        ('neon', 3200, 1000),
        ('core', 4200, 2000),
      ],
    );
    expect(worlds.where((world) => world.isPlayable).map((w) => w.id), [
      'volcanic',
      'rainbow',
    ]);
    expect(worlds.fold(0, (sum, world) => sum + world.questionCount), 70);
    expect(
      PlayerProgress(worlds.map((w) => record(w, w.maxScore))).totalScore,
      7000,
    );
  });

  test(
    'La puntuación por sí sola no sustituye completar el mundo anterior',
    () {
      final rainbow = worlds[1];
      final glacial = worlds[2];
      final empty = PlayerProgress([]);
      expect(empty.isUnlocked(volcanicWorld), isTrue);
      expect(empty.isUnlocked(rainbow), isFalse);
      final incompleteVolcanic = PlayerProgress([
        record(volcanicWorld, 700, completed: false),
      ]);
      expect(incompleteVolcanic.pointsUntil(rainbow), 0);
      expect(incompleteVolcanic.isUnlocked(rainbow), isFalse);
      final incompleteRainbow = PlayerProgress([
        record(volcanicWorld, 800),
        record(rainbow, 700, completed: false),
      ]);
      expect(incompleteRainbow.pointsUntil(glacial), 0);
      expect(incompleteRainbow.isUnlocked(glacial), isFalse);
      final completed = PlayerProgress([
        record(volcanicWorld, 800),
        record(rainbow, 700),
      ]);
      expect(completed.isUnlocked(glacial), isTrue);
      expect(glacial.isPlayable, isFalse);
    },
  );
}
