import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:retroquiz/data/questions_data.dart';
import 'package:retroquiz/models/question.dart';
import 'package:retroquiz/models/quiz_mode.dart';
import 'package:retroquiz/models/world.dart';
import 'package:retroquiz/models/world_progress.dart';
import 'package:retroquiz/screens/quiz_result_screen.dart';
import 'package:retroquiz/screens/quiz_screen.dart';
import 'package:retroquiz/screens/victory_screen.dart';
import 'package:retroquiz/screens/world_map_screen.dart';
import 'package:retroquiz/services/progress_service.dart';
import 'package:retroquiz/services/question_service.dart';
import 'package:retroquiz/services/seen_questions_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_session_test.dart' show sessionJson;

const primaryScores = [800, 700, 900, 1000, 800, 1600];
const secondaryScore = 800;

class ReviewFixture {
  ReviewFixture() {
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(respond),
    );
    progress = SupabaseProgressService(client);
    bank = ReviewBank(client);
  }

  late final SupabaseClient client;
  late final SupabaseProgressService progress;
  late final ReviewBank bank;
  final requests = <http.Request>[];

  Future<http.Response> respond(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    final Object body;
    if (path == '/auth/v1/token') {
      final input = jsonDecode(request.body) as Map<String, dynamic>;
      final user = (input['email'] as String).split('@').first;
      body = {
        ...sessionJson(expired: user == 'expired'),
        'user': {'id': user, 'aud': 'authenticated'},
      };
    } else if (path == '/rest/v1/world_progress' && request.method == 'GET') {
      final user = request.url.queryParameters['user_id']!.substring(3);
      final scores = user == 'primary' ? primaryScores : [secondaryScore];
      body = [
        for (final (i, score) in scores.indexed)
          {
            'user_id': user,
            'world_id': worlds[i].id,
            'best_score': score,
            'completed': true,
          },
      ];
    } else {
      fail('Operación inesperada: ${request.method} $path');
    }
    return http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      request: request,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  void expectOnlyReads() {
    final dataRequests = requests.where((r) => r.url.path.startsWith('/rest/'));
    expect(dataRequests, isNotEmpty);
    expect(dataRequests.map((r) => r.method), everyElement('GET'));
    expect(
      dataRequests.map((r) => r.url.path),
      everyElement('/rest/v1/world_progress'),
    );
  }

  Future<void> signIn(String user) async {
    await client.auth.signInWithPassword(
      email: '$user@example.com',
      password: 'test',
    );
  }

  Future<void> openMap(WidgetTester tester, {bool demo = false}) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: WorldMapScreen(
          isDemo: demo,
          progressService: progress,
          questionService: bank,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

class ReviewBank extends QuestionService {
  ReviewBank(super.client);

  int reads = 0;
  bool offline = false;
  Completer<void>? pending;

  // El contrato HTTP del banco se prueba por separado. El banco real de 180
  // activa decodificación fuera del reloj simulado de los tests de widgets.
  @override
  Future<List<Question>> loadQuestions() async {
    reads++;
    await pending?.future;
    if (offline) throw StateError('No se pudo cargar el banco de prueba.');
    return questionsData;
  }
}

Finder worldCard(World world) => find
    .ancestor(
      of: find.text('${world.order}. ${world.name}'),
      matching: find.byType(InkWell),
    )
    .first;

Finder reviewButton(World world) =>
    find.descendant(of: worldCard(world), matching: find.text('Repasar mundo'));

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<Set<String>> finishReview(
  WidgetTester tester,
  World world,
  int correct,
) async {
  final ids = <String>{};
  for (var i = 0; i < world.questionCount; i++) {
    expect(
      find.text('Pregunta ${i + 1} de ${world.questionCount}'),
      findsOneWidget,
    );
    expect(find.text('MODO REPASO — Sin puntos adicionales'), findsOneWidget);
    expect(find.textContaining('Puntos:'), findsNothing);
    final question = questionsData.singleWhere(
      (q) => find.text(q.text).evaluate().isNotEmpty,
    );
    expect(ids.add(question.id), isTrue);
    final buttons = tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .toList();
    expect(buttons, hasLength(4));
    final correctText = question.options[question.correctAnswerIndex];
    final correctIndex = buttons.indexWhere(
      (b) => (b.child! as Text).data!.substring(3) == correctText,
    );
    expect(correctIndex, isNonNegative);
    final answer = find.byKey(
      ValueKey('answer_${i < correct ? correctIndex : (correctIndex + 1) % 4}'),
    );
    await tester.ensureVisible(answer);
    await tester.tap(answer);
    await tester.tap(answer);
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(answer).onPressed, isNull);
    if (i < correct) {
      expect(find.text('¡Correcto!'), findsOneWidget);
      expect(find.textContaining('+100'), findsNothing);
    } else {
      expect(find.text('¡Incorrecto!'), findsOneWidget);
      expect(find.textContaining('Respuesta correcta:'), findsNothing);
      final correctButton = tester.widget<OutlinedButton>(
        find.byKey(ValueKey('answer_$correctIndex')),
      );
      expect(
        correctButton.style!.backgroundColor!.resolve({WidgetState.disabled}),
        const Color(0xFF1B5E20),
      );
    }
    final last = i == world.questionCount - 1;
    await tap(tester, find.text(last ? 'Ver resultado' : 'Avanzar'));
  }
  expect(
    tester.widget<QuizResultScreen>(find.byType(QuizResultScreen)).world,
    world,
  );
  expect(find.text('¡Repaso completado!'), findsOneWidget);
  expect(find.text(world.name), findsOneWidget);
  expect(find.text('Correctas: $correct'), findsOneWidget);
  expect(
    find.text('Incorrectas: ${world.questionCount - correct}'),
    findsOneWidget,
  );
  expect(
    find.text('Total de preguntas: ${world.questionCount}'),
    findsOneWidget,
  );
  expect(find.text('El repaso no modifica tu progreso.'), findsOneWidget);
  expect(find.textContaining('Puntuación'), findsNothing);
  expect(find.textContaining('Récord'), findsNothing);
  expect(find.text('Progreso guardado.'), findsNothing);
  expect(find.text('Ver victoria'), findsNothing);
  expect(find.byType(VictoryScreen), findsNothing);
  return ids;
}

void main() {
  late ReviewFixture fixture;
  const history = SeenQuestionsStore();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fixture = ReviewFixture();
  });

  tearDown(() => fixture.client.dispose());

  test('El acceso exige sesión propia, mundo habilitado y completado', () {
    final progress = PlayerProgress(const [
      WorldProgress(
        userId: 'a',
        worldId: 'volcanic',
        bestScore: 0,
        completed: true,
      ),
      WorldProgress(
        userId: 'a',
        worldId: 'rainbow',
        bestScore: 0,
        completed: true,
      ),
    ]);
    expect(progress.reviewAccess(volcanicWorld, 'a')?.world, volcanicWorld);
    expect(progress.reviewAccess(volcanicWorld, 'b'), isNull);
    expect(progress.reviewAccess(volcanicWorld, null), isNull);
    expect(progress.reviewAccess(worlds[1], 'a'), isNull);
    expect(PlayerProgress([]).reviewAccess(volcanicWorld, 'a'), isNull);
  });

  testWidgets(
    'Diez preguntas y resultados educativos sin escrituras ni cambios en mapa',
    (tester) async {
      await fixture.signIn('primary');
      await fixture.openMap(tester);
      expect(find.text('Puntuación acumulada: 5800'), findsOneWidget);
      await tap(tester, reviewButton(volcanicWorld));
      final reviewed = await finishReview(tester, volcanicWorld, 2);
      await tap(tester, find.text('Volver al mapa'));
      expect(find.text('Puntuación acumulada: 5800'), findsOneWidget);
      expect(
        find.descendant(
          of: worldCard(volcanicWorld),
          matching: find.text('Mejor puntuación: ${primaryScores.first}'),
        ),
        findsOneWidget,
      );
      expect(find.text('Completado'), findsNWidgets(6));
      expect(find.text('Bloqueado'), findsNothing);
      expect(await history.load('primary'), reviewed);
      expect(await history.load('secondary'), isEmpty);
      fixture.expectOnlyReads();
    },
  );

  testWidgets(
    'Núcleo conserva Polímata y permite repetir el repaso con nuevas preguntas',
    (tester) async {
      await fixture.signIn('primary');
      await fixture.openMap(tester);
      await tap(tester, reviewButton(worlds.last));
      final reviewed = await finishReview(tester, worlds.last, 20);
      await tap(tester, find.text('Repasar de nuevo'));
      expect(find.text('Pregunta 1 de 20'), findsOneWidget);
      final next = questionsData.singleWhere(
        (q) => find.text(q.text).evaluate().isNotEmpty,
      );
      expect(reviewed, isNot(contains(next.id)));
      expect(fixture.bank.reads, 2);
      await tap(tester, find.byType(BackButton));
      expect(find.text('Puntuación acumulada: 5800'), findsOneWidget);
      expect(find.text('Polímata'), findsOneWidget);
      expect(await history.load('primary'), {...reviewed, next.id});
      fixture.expectOnlyReads();
    },
  );

  testWidgets(
    'Cuenta secundaria ofrece repaso y récord solo en su mundo completado',
    (tester) async {
      await fixture.signIn('secondary');
      await fixture.openMap(tester);
      expect(
        find.text('Puntuación acumulada: $secondaryScore'),
        findsOneWidget,
      );
      expect(reviewButton(volcanicWorld), findsOneWidget);
      expect(reviewButton(worlds[1]), findsNothing);
      expect(reviewButton(worlds[2]), findsNothing);
      expect(find.text('Repasar mundo'), findsOneWidget);
      expect(find.text('Polímata'), findsNothing);
      await tap(tester, find.text('Mejorar récord'));
      expect(
        tester.widget<QuizScreen>(find.byType(QuizScreen)).mode,
        QuizMode.adventure,
      );
      expect(find.text('Puntos: 0'), findsOneWidget);
      final shown = questionsData.singleWhere(
        (q) => find.text(q.text).evaluate().isNotEmpty,
      );
      await tap(tester, find.byType(BackButton));
      expect(await history.load('secondary'), {shown.id});
      expect(await history.load('primary'), isEmpty);
      expect(
        find.text('Puntuación acumulada: $secondaryScore'),
        findsOneWidget,
      );
      expect(find.text('Mejor puntuación: $secondaryScore'), findsOneWidget);
      fixture.expectOnlyReads();
    },
  );

  testWidgets(
    'La demo no ofrece repaso ni registra preguntas con sesión previa',
    (tester) async {
      await fixture.signIn('primary');
      await fixture.openMap(tester, demo: true);
      expect(find.text('Repasar mundo'), findsNothing);
      await tap(tester, find.text('1. Planeta Volcánico'));
      expect(
        tester.widget<QuizScreen>(find.byType(QuizScreen)).mode,
        QuizMode.demo,
      );
      expect(await history.load('primary'), isEmpty);
      expect(fixture.requests.map((r) => r.url.path), ['/auth/v1/token']);
    },
  );

  testWidgets(
    'Un error de banco permite reintentar sin duplicar la solicitud',
    (tester) async {
      await fixture.signIn('primary');
      fixture.bank.offline = true;
      await fixture.openMap(tester);
      await tap(tester, reviewButton(volcanicWorld));
      expect(
        find.textContaining('No se pudieron cargar las preguntas.'),
        findsOneWidget,
      );
      expect(await history.load('primary'), isEmpty);
      fixture.bank.offline = false;
      final retry = find.text('Reintentar carga');
      await tester.tap(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('Pregunta 1 de 10'), findsOneWidget);
      expect(fixture.bank.reads, 2);
      fixture.expectOnlyReads();
    },
  );

  testWidgets(
    'Salir durante la carga descarta la pregunta y no cambia historial',
    (tester) async {
      await fixture.signIn('primary');
      await fixture.openMap(tester);
      final pending = fixture.bank.pending = Completer<void>();
      await tester.tap(reviewButton(volcanicWorld));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(WorldMapScreen), findsOneWidget);
      expect(await history.load('primary'), isEmpty);
      expect(tester.takeException(), isNull);
      fixture.expectOnlyReads();
    },
  );

  testWidgets('Una sesión vencida no habilita el repaso', (tester) async {
    await fixture.signIn('primary');
    await fixture.openMap(tester);
    final button = reviewButton(volcanicWorld);
    expect(button, findsOneWidget);
    await fixture.signIn('expired');
    expect(fixture.progress.activeUserId, isNull);
    await tap(tester, button);
    expect(find.text('Repasar mundo'), findsNothing);
    expect(fixture.bank.reads, 0);
  });

  testWidgets('Las opciones y la partida caben con texto ampliado', (
    tester,
  ) async {
    await fixture.signIn('secondary');
    await fixture.openMap(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(find.text('Mejorar récord'), findsOneWidget);
    await tap(tester, reviewButton(volcanicWorld));
    expect(find.text('Pregunta 1 de 10'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Una autorización previa no permite iniciar con otra cuenta', (
    tester,
  ) async {
    await fixture.signIn('secondary');
    final access = (await fixture.progress.loadProgress()).reviewAccess(
      volcanicWorld,
      'secondary',
    )!;
    await fixture.signIn('primary');
    await tester.pumpWidget(
      MaterialApp(
        home: QuizScreen.review(
          access: access,
          progressService: fixture.progress,
          questionService: fixture.bank,
        ),
      ),
    );
    expect(
      find.text('Inicia sesión de nuevo para repasar este mundo.'),
      findsOneWidget,
    );
    expect(fixture.bank.reads, 0);
  });
}
