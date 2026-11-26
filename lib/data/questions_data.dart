import 'dart:math';

import '../models/question.dart';
import 'official_questions.dart';

export 'official_questions.dart';

List<Question> selectGameQuestions({
  required int count,
  List<Question> bank = questionsData,
  Random? random,
}) {
  RangeError.checkValueInInterval(count, 1, bank.length, 'count');
  final generator = random ?? Random();
  final byCategory = <String, List<Question>>{};
  for (final question in bank) {
    byCategory.putIfAbsent(question.category, () => []).add(question);
  }
  for (final questions in byCategory.values) {
    questions.shuffle(generator);
  }

  final selected = <Question>[];
  // Cada ronda toma una pregunta por categoría y mezcla su orden.
  while (selected.length < count) {
    final round =
        byCategory.values.where((questions) => questions.isNotEmpty).toList()
          ..shuffle(generator);
    if (round.length > 1 &&
        selected.isNotEmpty &&
        round.first.last.category == selected.last.category) {
      final first = round.first;
      round[0] = round[1];
      round[1] = first;
    }
    for (final category in round.take(count - selected.length)) {
      selected.add(category.removeLast());
    }
  }

  return selected.map((question) {
    final correctAnswer = question.options[question.correctAnswerIndex];
    final options = List<String>.of(question.options)..shuffle(generator);
    return Question(
      id: question.id,
      category: question.category,
      text: question.text,
      options: List.unmodifiable(options),
      correctAnswerIndex: options.indexOf(correctAnswer),
    );
  }).toList();
}
