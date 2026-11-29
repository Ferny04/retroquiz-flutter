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
      'glacial',
      'cosmic',
      'neon',
      'core',
    ]);
    expect(worlds.fold(0, (sum, world) => sum + world.questionCount), 70);
    final perfect = PlayerProgress(worlds.map((w) => record(w, w.maxScore)));
    expect(perfect.totalScore, 7000);
    expect(perfect.isAdventureCompleted, isTrue);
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
      expect(glacial.isPlayable, isTrue);
    },
  );

  for (final (world, scores) in [
    (worlds[2], [700, 800]),
    (worlds[3], [700, 800, 800]),
    (worlds[4], [700, 800, 800, 900]),
    (worlds[5], [700, 800, 800, 900, 1000]),
  ]) {
    test('${world.name} exige el umbral y el mundo anterior completado', () {
      final previous = worlds[world.order - 2];
      final earlier = [
        for (var i = 0; i < scores.length - 1; i++)
          record(worlds[i], scores[i]),
      ];
      final underThreshold = PlayerProgress([
        ...earlier,
        record(previous, scores.last - 100),
      ]);
      expect(underThreshold.pointsUntil(world), 100);
      expect(underThreshold.isUnlocked(world), isFalse);

      final unfinished = PlayerProgress([
        ...earlier,
        record(previous, scores.last, completed: false),
      ]);
      expect(unfinished.pointsUntil(world), 0);
      expect(unfinished.isUnlocked(world), isFalse);

      final ready = PlayerProgress([...earlier, record(previous, scores.last)]);
      expect(ready.totalScore, world.requiredPoints);
      expect(ready.isUnlocked(world), isTrue);
    });
  }

  test('Polímata depende de la finalización del Núcleo, incluso con cero', () {
    final core = worlds.last;
    final earlier = [
      for (final (index, score) in [700, 800, 800, 900, 1000].indexed)
        record(worlds[index], score),
    ];
    expect(PlayerProgress(earlier).isAdventureCompleted, isFalse);
    expect(
      PlayerProgress([...earlier, record(core, 1000, completed: false)])
          .isAdventureCompleted,
      isFalse,
    );
    final completed = PlayerProgress([...earlier, record(core, 0)]);
    expect(completed.totalScore, 4200);
    expect(completed.isAdventureCompleted, isTrue);
  });
}
