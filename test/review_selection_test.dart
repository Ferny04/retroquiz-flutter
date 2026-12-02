import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:retroquiz/data/questions_data.dart';
import 'package:retroquiz/services/seen_questions_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final count in [10, 20]) {
    test('Selecciona $count preguntas nuevas, únicas y variadas', () {
      final seen = questionsData.take(5).map((question) => question.id).toSet();
      final selected = selectGameQuestions(
        count: count,
        seenQuestionIds: seen,
        random: Random(10),
      );
      final ids = selected.map((question) => question.id).toSet();
      expect(ids, hasLength(count));
      expect(ids.intersection(seen), isEmpty);
      expect(
        selected.map((question) => question.category).toSet(),
        hasLength(6),
      );
      for (var i = 1; i < selected.length; i++) {
        expect(selected[i].category, isNot(selected[i - 1].category));
      }
    });
  }

  test(
    'Con agotamiento parcial toma todas las nuevas y completa con vistas',
    () {
      final unseen = {'001', '002', '003'};
      final seen = questionsData.map((question) => question.id).toSet()
        ..removeAll(unseen);
      final selected = selectGameQuestions(
        count: 20,
        seenQuestionIds: seen,
        random: Random(9),
      );
      final ids = selected.map((question) => question.id).toSet();
      expect(ids, hasLength(20));
      expect(ids, containsAll(unseen));
      expect(ids.intersection(seen), hasLength(17));
      expect(
        selected.map((question) => question.category).toSet(),
        hasLength(6),
      );
    },
  );

  test('Con el banco agotado reutiliza sin duplicar y conserva las claves', () {
    final originals = {
      for (final question in questionsData) question.id: question,
    };
    final selected = selectGameQuestions(
      count: 20,
      seenQuestionIds: originals.keys.toSet(),
      random: Random(42),
    );
    expect(selected.map((question) => question.id).toSet(), hasLength(20));
    for (final question in selected) {
      final original = originals[question.id]!;
      expect(question.options, hasLength(4));
      expect(
        question.options[question.correctAnswerIndex],
        original.options[original.correctAnswerIndex],
      );
    }
  });

  test('Un banco con IDs duplicados cuenta cada pregunta una sola vez', () {
    final bank = [...questionsData.take(10), questionsData.first];
    expect(
      selectGameQuestions(count: 10, bank: bank).map((q) => q.id).toSet(),
      hasLength(10),
    );
    expect(() => selectGameQuestions(count: 11, bank: bank), throwsRangeError);
  });

  test(
    'El historial persiste tras recargar preferencias y separa cuentas',
    () async {
      SharedPreferences.setMockInitialValues({});
      const store = SeenQuestionsStore();
      await Future.wait([
        store.record('cuenta-a', '001'),
        store.record('cuenta-a', '002'),
        store.record('cuenta-a', '001'),
        store.record('cuenta-b', '151'),
      ]);
      final preferences = await SharedPreferences.getInstance();
      await preferences.reload();
      expect(await const SeenQuestionsStore().load('cuenta-a'), {'001', '002'});
      expect(await const SeenQuestionsStore().load('cuenta-b'), {'151'});
      expect(await store.load('cuenta-nueva'), isEmpty);
    },
  );
}
