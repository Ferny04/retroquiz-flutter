import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:retroquiz/data/questions_data.dart';
import 'package:retroquiz/models/question.dart';
import 'package:retroquiz/models/world.dart';
import 'package:retroquiz/screens/quiz_screen.dart';
import 'package:retroquiz/services/question_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeQuestionService extends QuestionService {
  FakeQuestionService(super.client);

  int queries = 0;
  bool offline = true;

  @override
  Future<List<Question>> loadQuestions() async {
    queries++;
    if (offline) throw const SocketException('Sin conexión');
    return questionsData;
  }
}

void main() {
  late SupabaseClient client;
  late QuestionService service;
  late List<Map<String, Object>> rows;
  late bool offline;
  late int queries;

  setUp(() {
    queries = 0;
    offline = false;
    rows = [
      for (final question in questionsData)
        {
          'id': question.id,
          'category': question.category,
          'question_text': question.text,
          'options': question.options,
          'correct_answer_index': question.correctAnswerIndex,
        },
    ];
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        queries++;
        expect(request.method, 'GET');
        expect(request.url.path, '/rest/v1/question_bank');
        expect(request.url.queryParameters['order'], 'id.asc.nullslast');
        if (offline) throw const SocketException('Sin conexión');
        return http.Response.bytes(
          utf8.encode(jsonEncode(rows)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    );
    service = QuestionService(client);
  });

  tearDown(() => client.dispose());

  test('Carga y convierte el banco remoto en una consulta', () async {
    final questions = await service.loadQuestions();
    expect(queries, 1);
    for (final (index, question) in questions.indexed) {
      final original = questionsData[index];
      expect(question.id, original.id);
      expect(question.category, original.category);
      expect(question.text, original.text);
      expect(question.options, original.options);
      expect(question.correctAnswerIndex, original.correctAnswerIndex);
    }
    expect(questions, hasLength(180));
  });

  test('Rechaza un banco remoto incompleto', () async {
    rows.removeLast();
    await expectLater(service.loadQuestions(), throwsFormatException);
  });

  testWidgets('Un cuestionario con Supabase permite reintentar la carga', (
    tester,
  ) async {
    final fakeService = FakeQuestionService(client);
    await tester.pumpWidget(
      MaterialApp(
        home: QuizScreen(
          world: worlds[1],
          isDemo: false,
          questionService: fakeService,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se pudieron cargar las preguntas.'),
      findsOneWidget,
    );
    fakeService.offline = false;
    await tester.tap(find.text('Reintentar carga'));
    await tester.pumpAndSettle();
    expect(find.text('Pregunta 1 de 10'), findsOneWidget);
    expect(fakeService.queries, 2);
  });

  testWidgets(
    'La demostración carga el banco local incluso con servicio remoto',
    (tester) async {
      offline = true;
      await tester.pumpWidget(
        MaterialApp(
          home: QuizScreen(world: volcanicWorld, questionService: service),
        ),
      );
      expect(find.text('Pregunta 1 de 10'), findsOneWidget);
      expect(queries, 0);
    },
  );
}
