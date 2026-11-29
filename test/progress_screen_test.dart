import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retroquiz/data/questions_data.dart';
import 'package:retroquiz/models/world.dart';
import 'package:retroquiz/models/world_progress.dart';
import 'package:retroquiz/screens/quiz_result_screen.dart';
import 'package:retroquiz/screens/quiz_screen.dart';
import 'package:retroquiz/screens/victory_screen.dart';
import 'package:retroquiz/screens/world_map_screen.dart';
import 'package:retroquiz/services/progress_service.dart';

class FakeProgressService extends ProgressService {
  @override
  String? currentUserId = 'jugador';
  final _accounts = <String?, Map<String, WorldProgress>>{};
  Map<String, WorldProgress> get stored =>
      _accounts.putIfAbsent(currentUserId, () => {});
  int loads = 0;
  int saves = 0;
  bool offline = false;
  Completer<void>? pendingSave;

  @override
  Future<PlayerProgress> loadProgress() async {
    loads++;
    if (offline) throw const SocketException('Sin conexión');
    return PlayerProgress(stored.values);
  }

  @override
  Future<ProgressUpdate> saveProgress({
    required World world,
    required String userId,
    required int score,
  }) async {
    saves++;
    if (pendingSave != null) await pendingSave!.future;
    if (offline) throw const SocketException('Sin conexión');
    if (userId != currentUserId) throw StateError('Sesión cambiada');
    final previous = stored[world.id]?.bestScore;
    final best = previous ?? 0;
    final progress = stored[world.id] = WorldProgress(
      userId: userId,
      worldId: world.id,
      bestScore: score > best ? score : best,
      completed: true,
    );
    return ProgressUpdate(progress: progress, previousBestScore: previous);
  }
}

Future<void> openMap(
  WidgetTester tester,
  FakeProgressService service, {
  bool demo = false,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: WorldMapScreen(isDemo: demo, progressService: service),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> finishGame(
  WidgetTester tester,
  int correctCount, {
  VoidCallback? beforeFinish,
  World world = volcanicWorld,
}) async {
  await tapLabel(tester, '${world.order}. ${world.name}');
  expect(tester.widget<QuizScreen>(find.byType(QuizScreen)).world, world);
  expect(tester.widget<Icon>(find.byIcon(world.icon)).color, world.accent);
  expect(tester.widget<Card>(find.byType(Card)).color, world.surface);
  final questionIds = <String>{};
  final categories = <String, int>{};
  for (int i = 0; i < world.questionCount; i++) {
    expect(
      find.text('Pregunta ${i + 1} de ${world.questionCount}'),
      findsOneWidget,
    );
    final question = questionsData.singleWhere(
      (q) => find.text(q.text).evaluate().isNotEmpty,
    );
    expect(questionIds.add(question.id), isTrue);
    categories.update(
      question.category,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    final correctText = question.options[question.correctAnswerIndex];
    final options = tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .toList();
    final correct = options.indexWhere(
      (button) => (button.child! as Text).data!.substring(3) == correctText,
    );
    expect(correct, isNonNegative);
    final answer = find.byKey(
      ValueKey('answer_${i < correctCount ? correct : (correct + 1) % 4}'),
    );
    await tester.ensureVisible(answer);
    await tester.tap(answer);
    await tester.tap(answer);
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(answer).onPressed, isNull);
    final last = i == world.questionCount - 1;
    if (last) beforeFinish?.call();
    await tapLabel(tester, last ? 'Ver resultado' : 'Avanzar');
  }
  expect(categories, hasLength(6));
  expect(
    categories.values,
    everyElement(
      inInclusiveRange(
        world.questionCount ~/ 6,
        (world.questionCount + 5) ~/ 6,
      ),
    ),
  );
  expect(
    tester.widget<QuizResultScreen>(find.byType(QuizResultScreen)).world,
    world,
  );
  expect(tester.widget<Icon>(find.byIcon(world.icon)).color, world.accent);
  expect(tester.widget<Card>(find.byType(Card)).color, world.surface);
  expect(
    find.text('Total de preguntas: ${world.questionCount}'),
    findsOneWidget,
  );
  expect(find.text('Correctas: $correctCount'), findsOneWidget);
  expect(
    find.text('Incorrectas: ${world.questionCount - correctCount}'),
    findsOneWidget,
  );
  expect(
    find.text('Puntuación total: ${correctCount * pointsPerCorrectAnswer}'),
    findsOneWidget,
  );
}

void main() {
  testWidgets('El mapa recarga los records y aplica los dos umbrales', (
    tester,
  ) async {
    final service = FakeProgressService();
    await openMap(tester, service);
    expect(find.text('Disponible'), findsOneWidget);
    expect(find.text('Bloqueado'), findsNWidgets(5));
    await finishGame(tester, 6);
    expect(find.text('Progreso guardado.'), findsOneWidget);
    expect(find.text('Récord guardado: 600'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 600'), findsOneWidget);
    expect(find.text('Completado'), findsOneWidget);
    expect(find.text('Reino Arcoíris: faltan 100 puntos.'), findsOneWidget);
    await tapLabel(tester, '2. Reino Arcoíris');
    expect(find.text('Mapa de mundos'), findsOneWidget);

    await finishGame(tester, 8);
    expect(find.text('Récord anterior: 600'), findsOneWidget);
    expect(find.text('Récord guardado: 800'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Desbloqueado'), findsOneWidget);

    await finishGame(tester, 5);
    expect(find.text('Récord anterior: 800'), findsOneWidget);
    expect(find.text('Récord guardado: 800'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 800'), findsOneWidget);

    await finishGame(tester, 6, world: worlds[1]);
    expect(find.text('Reino Arcoíris'), findsOneWidget);
    expect(find.text('Récord guardado: 600'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 1400'), findsOneWidget);
    expect(find.text('Planeta Glacial: faltan 100 puntos.'), findsOneWidget);
    expect(find.text('Desbloqueado'), findsNothing);

    await finishGame(tester, 7, world: worlds[1]);
    expect(find.text('Récord anterior: 600'), findsOneWidget);
    expect(find.text('Récord guardado: 700'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 1500'), findsOneWidget);
    expect(find.text('Desbloqueado'), findsOneWidget);
    await tapLabel(tester, '3. Planeta Glacial');
    expect(find.byType(QuizScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Mapa de mundos'), findsOneWidget);
    expect(service.saves, 5);

    await tester.pumpWidget(const SizedBox());
    await openMap(tester, service);
    expect(find.text('Puntuación acumulada: 1500'), findsOneWidget);
    expect(find.text('Mejor puntuación: 800'), findsOneWidget);
    expect(find.text('Mejor puntuación: 700'), findsOneWidget);
    expect(find.text('Desbloqueado'), findsOneWidget);
  });

  testWidgets('Glacial y Selva guardan sus récords y desbloquean Ciudad Neón', (
    tester,
  ) async {
    final service = FakeProgressService();
    final glacial = worlds[2];
    final cosmic = worlds[3];
    final neon = worlds[4];
    for (final (world, score) in [(volcanicWorld, 700), (worlds[1], 800)]) {
      await service.saveProgress(
        world: world,
        userId: service.currentUserId!,
        score: score,
      );
    }
    await openMap(tester, service);
    expect(find.text('Puntuación acumulada: 1500'), findsOneWidget);
    expect(find.text('Desbloqueado'), findsOneWidget);
    await tapLabel(tester, '4. Selva Cósmica');
    expect(find.byType(QuizScreen), findsNothing);

    await finishGame(tester, 7, world: glacial);
    expect(find.text('Progreso guardado.'), findsOneWidget);
    expect(service.stored['glacial']?.bestScore, 700);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 2200'), findsOneWidget);
    expect(find.text('Selva Cósmica: faltan 100 puntos.'), findsOneWidget);
    await tapLabel(tester, '4. Selva Cósmica');
    expect(find.byType(QuizScreen), findsNothing);

    await finishGame(tester, 8, world: glacial);
    expect(find.text('Récord anterior: 700'), findsOneWidget);
    expect(find.text('Récord guardado: 800'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 2300'), findsOneWidget);
    expect(find.text('Desbloqueado'), findsOneWidget);

    await finishGame(tester, 5, world: glacial);
    expect(find.text('Récord anterior: 800'), findsOneWidget);
    expect(find.text('Récord guardado: 800'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 2300'), findsOneWidget);
    expect(find.text('Desbloqueado'), findsOneWidget);

    await finishGame(tester, 9, world: cosmic);
    expect(find.text('Récord guardado: 900'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 3200'), findsOneWidget);
    expect(find.text('Mejor puntuación: 900'), findsOneWidget);
    expect(service.stored.map((id, row) => MapEntry(id, row.bestScore)), {
      'volcanic': 700,
      'rainbow': 800,
      'glacial': 800,
      'cosmic': 900,
    });
    expect(find.text('Desbloqueado'), findsOneWidget);
    await tapLabel(tester, '${neon.order}. ${neon.name}');
    expect(find.text('Pregunta 1 de 10'), findsOneWidget);
    expect(service.saves, 6);
  });

  testWidgets('Neón desbloquea Núcleo y Polímata se conserva por cuenta', (
    tester,
  ) async {
    final service = FakeProgressService();
    final neon = worlds[4];
    final core = worlds.last;
    for (final (index, score) in [700, 800, 800, 900].indexed) {
      await service.saveProgress(
        world: worlds[index],
        userId: service.currentUserId!,
        score: score,
      );
    }
    await openMap(tester, service);
    expect(find.text('Puntuación acumulada: 3200'), findsOneWidget);
    expect(find.text('Polímata'), findsNothing);
    await tapLabel(tester, '6. Núcleo del Universo');
    expect(find.byType(QuizScreen), findsNothing);

    await finishGame(tester, 8, world: neon);
    expect(service.stored['neon']?.bestScore, 800);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 4000'), findsOneWidget);
    expect(
      find.text('Núcleo del Universo: faltan 200 puntos.'),
      findsOneWidget,
    );
    await tapLabel(tester, '6. Núcleo del Universo');
    expect(find.byType(QuizScreen), findsNothing);

    await finishGame(tester, 10, world: neon);
    expect(find.text('Récord anterior: 800'), findsOneWidget);
    expect(find.text('Récord guardado: 1000'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 4200'), findsOneWidget);
    expect(find.text('Desbloqueado'), findsOneWidget);

    await finishGame(
      tester,
      15,
      world: core,
      beforeFinish: () {
        service.pendingSave = Completer<void>();
        service.offline = true;
      },
    );
    expect(find.text('Guardando progreso…'), findsOneWidget);
    expect(find.text('Ver victoria'), findsNothing);
    expect(find.text('Polímata'), findsNothing);
    service.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se pudo guardar el progreso.'),
      findsOneWidget,
    );
    expect(find.text('Puntuación total: 1500'), findsOneWidget);
    expect(find.text('Ver victoria'), findsNothing);
    expect(find.text('Polímata'), findsNothing);
    expect(service.stored['core'], isNull);

    service.offline = false;
    await tapLabel(tester, 'Reintentar guardado');
    expect(find.text('Progreso guardado.'), findsOneWidget);
    final saves = service.saves;
    service.offline = true;
    await tapLabel(tester, 'Ver victoria');
    expect(find.byType(VictoryScreen), findsNothing);
    expect(find.text('Progreso guardado.'), findsOneWidget);
    service.offline = false;
    final openVictory = tester
        .widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Reintentar carga de victoria'),
        )
        .onPressed!;
    openVictory();
    openVictory();
    await tester.pumpAndSettle();
    expect(service.saves, saves);
    expect(find.byType(VictoryScreen, skipOffstage: false), findsOneWidget);
    expect(find.text('Polímata'), findsOneWidget);
    expect(find.text('Puntuación del Núcleo: 1500'), findsOneWidget);
    expect(find.text('Puntuación acumulada: 5700'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Mapa de mundos'), findsOneWidget);
    expect(find.text('Completado'), findsNWidgets(6));
    expect(find.text('Polímata'), findsOneWidget);

    await finishGame(tester, 10, world: core);
    expect(find.text('Récord guardado: 1500'), findsOneWidget);
    await tapLabel(tester, 'Ver victoria');
    expect(find.text('Puntuación del Núcleo: 1000'), findsOneWidget);
    expect(find.text('Puntuación acumulada: 5700'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    await finishGame(tester, 18, world: core);
    expect(find.text('Récord guardado: 1800'), findsOneWidget);
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Puntuación acumulada: 6000'), findsOneWidget);
    expect(service.stored, hasLength(6));

    await tester.pumpWidget(const SizedBox());
    await openMap(tester, service);
    expect(find.text('Polímata'), findsOneWidget);
    expect(find.byType(VictoryScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    service.currentUserId = 'segunda-cuenta';
    await service.saveProgress(
      world: volcanicWorld,
      userId: 'segunda-cuenta',
      score: 700,
    );
    await openMap(tester, service);
    expect(find.text('Puntuación acumulada: 700'), findsOneWidget);
    expect(find.text('Polímata'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    service.currentUserId = 'jugador';
    await openMap(tester, service, demo: true);
    expect(find.text('Polímata'), findsNothing);
    expect(find.text('Puntuación acumulada: 6000'), findsNothing);
  });

  testWidgets('Demo con sesión existente no consulta ni guarda progreso', (
    tester,
  ) async {
    final service = FakeProgressService();
    await openMap(tester, service, demo: true);
    await finishGame(tester, 10);
    expect(
      find.text('Demostración: el progreso no se guarda.'),
      findsOneWidget,
    );
    await tapLabel(tester, 'Volver al mapa');
    expect(service.loads, 0);
    expect(service.saves, 0);
    expect(find.text('Bloqueado'), findsNWidgets(5));
    expect(find.text('Polímata'), findsNothing);
  });

  testWidgets('Abandonar antes de terminar no guarda', (tester) async {
    final service = FakeProgressService();
    await openMap(tester, service);
    await tapLabel(tester, '1. Planeta Volcánico');
    await tester.tap(find.byKey(const ValueKey('answer_0')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(service.saves, 0);
    expect(find.text('Polímata'), findsNothing);
  });

  testWidgets('Errores de carga y guardado permiten reintentar', (
    tester,
  ) async {
    final service = FakeProgressService()..offline = true;
    await openMap(tester, service);
    expect(
      find.textContaining('No se pudo cargar el progreso.'),
      findsOneWidget,
    );
    service.offline = false;
    await tapLabel(tester, 'Reintentar carga');
    expect(service.loads, 2);
    expect(find.textContaining('No se pudo cargar el progreso.'), findsNothing);
    service.offline = true;
    await finishGame(tester, 0);
    expect(
      find.textContaining('No se pudo guardar el progreso.'),
      findsOneWidget,
    );
    expect(find.textContaining('Progreso guardado.'), findsNothing);
    service.offline = false;
    service.pendingSave = Completer<void>();
    final callback = tester
        .widget<TextButton>(
          find.widgetWithText(TextButton, 'Reintentar guardado'),
        )
        .onPressed!;
    callback();
    callback();
    await tester.pump();
    expect(service.saves, 2);
    expect(find.text('Guardando progreso…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Guardando progreso…'), findsOneWidget);
    service.pendingSave!.complete();
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Volver al mapa');
    expect(find.text('Mejor puntuación: 0'), findsOneWidget);
    expect(find.text('Bloqueado'), findsNWidgets(5));
  });

  testWidgets('Cambiar de usuario durante una partida impide guardar', (
    tester,
  ) async {
    final service = FakeProgressService();
    await openMap(tester, service);
    await finishGame(
      tester,
      6,
      beforeFinish: () => service.currentUserId = null,
    );
    expect(
      find.textContaining('No se pudo guardar el progreso.'),
      findsOneWidget,
    );
    expect(service.stored, isEmpty);
  });
}
