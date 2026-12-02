import 'dart:math';

import '../models/question.dart';
import 'official_questions.dart';

export 'official_questions.dart';

List<Question> selectGameQuestions({
  required int count,
  List<Question> bank = questionsData,
  Set<String> seenQuestionIds = const {},
  Random? random,
}) {
  final byId = <String, Question>{};
  for (final question in bank) {
    byId.putIfAbsent(question.id, () => question);
  }
  RangeError.checkValueInInterval(count, 1, byId.length, 'count');
  final generator = random ?? Random();
  final unseen = byId.values
      .where((question) => !seenQuestionIds.contains(question.id))
      .toList();
  final List<Question> selected;
  if (unseen.length >= count) {
    selected = _takeByCategory(unseen, count, generator);
  } else {
    final seen = byId.values.where(
      (question) => seenQuestionIds.contains(question.id),
    );
    final reused = _takeByCategory(seen, count - unseen.length, generator);
    selected = unseen.isEmpty
        ? reused
        : _takeByCategory([...unseen, ...reused], count, generator);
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

List<Question> _takeByCategory(
  Iterable<Question> bank,
  int count,
  Random generator,
) {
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

  return selected;
}
