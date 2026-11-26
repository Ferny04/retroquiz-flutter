import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:retroquiz/data/questions_data.dart';

void main() {
  const categories = [
    'Música',
    'Videojuegos',
    'Cine',
    'Historia',
    'Ciencias',
    'Geografía',
  ];

  test('El banco contiene 180 preguntas válidas con la clave oficial', () {
    const answerKey =
        'BACDBAACBCBADBBBBCBACBCABCDBAB'
        'BBBBBBABBBBBBBBBBBBBBBBBBBBBBB'
        'BBBBABBBBBBBABBBBBABBBBBBBBABA'
        'BBABBBBBBBBBBBBBBABBBBBABBBBBB'
        'BBBBBBBBBBBBBBBBBBBBBBBBBBBBBB'
        'BBBBBBBBBBBBBBBBBBBBBBBBBBBBBB';
    expect(questionsData, hasLength(180));
    expect(questionsData.map((q) => q.id).toSet(), hasLength(180));
    expect(questionsData.map((q) => q.text).toSet(), hasLength(180));
    for (final (index, question) in questionsData.indexed) {
      expect(question.id, (index + 1).toString().padLeft(3, '0'));
      expect(question.category, categories[index ~/ 30]);
      expect(question.text, isNotEmpty);
      expect(question.options, hasLength(4));
      expect(question.options.toSet(), hasLength(4));
      expect(question.options.every((option) => option.isNotEmpty), isTrue);
      expect(question.correctAnswerIndex, inInclusiveRange(0, 3));
      final expectedIndex = 'ABCD'.indexOf(answerKey[index]);
      expect(question.correctAnswerIndex, expectedIndex, reason: question.id);
    }
  });

  for (final count in [10, 20]) {
    test('$count preguntas únicas, variadas y con categorías alternadas', () {
      final selections = <String>{};
      for (int seed = 0; seed < 100; seed++) {
        final questions = selectGameQuestions(
          count: count,
          random: Random(seed),
        );
        expect(questions, hasLength(count));
        expect(questions.map((q) => q.id).toSet(), hasLength(count));
        expect(questions.map((q) => q.category).toSet(), categories.toSet());
        final counts = categories.map(
          (category) => questions.where((q) => q.category == category).length,
        );
        expect(
          counts,
          everyElement(inInclusiveRange(count ~/ 6, (count / 6).ceil())),
        );
        for (var i = 1; i < count; i++) {
          expect(questions[i].category, isNot(questions[i - 1].category));
        }
        expect(
          questions.every(
            (q) => questionsData.any((original) => original.id == q.id),
          ),
          isTrue,
        );
        selections.add(questions.map((q) => q.id).join(','));
      }
      expect(selections.length, greaterThan(1));
      expect(questionsData, hasLength(180));
    });
  }

  test('Barajar conserva la respuesta correcta y no modifica el banco', () {
    final originalOptions = [
      for (final q in questionsData) List<String>.from(q.options),
    ];
    final originalIndexes = questionsData
        .map((q) => q.correctAnswerIndex)
        .toList();
    final orders = <String, Set<String>>{};
    for (int seed = 0; seed < 8; seed++) {
      for (final question in selectGameQuestions(
        count: 180,
        random: Random(seed),
      )) {
        final original = questionsData.singleWhere((q) => q.id == question.id);
        expect(question.text, original.text);
        expect(question.category, original.category);
        expect(question.options, hasLength(4));
        expect(question.options.toSet(), original.options.toSet());
        expect(identical(question.options, original.options), isFalse);
        expect(
          question.options[question.correctAnswerIndex],
          original.options[original.correctAnswerIndex],
        );
        orders
            .putIfAbsent(question.id, () => <String>{})
            .add(question.options.join('|'));
      }
    }
    expect(orders, hasLength(180));
    expect(orders.values.every((variants) => variants.length > 1), isTrue);
    for (int i = 0; i < questionsData.length; i++) {
      expect(questionsData[i].options, originalOptions[i]);
      expect(questionsData[i].correctAnswerIndex, originalIndexes[i]);
    }
  });
}
