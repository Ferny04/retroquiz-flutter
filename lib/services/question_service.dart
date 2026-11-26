import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/question.dart';

class QuestionService {
  const QuestionService(this.client);

  final SupabaseClient client;

  Future<List<Question>> loadQuestions() async {
    final data = await client
        .from('question_bank')
        .select('id, category, question_text, options, correct_answer_index')
        .order('id', ascending: true)
        .timeout(const Duration(seconds: 15));
    final questions = data.map(Question.fromJson).toList();
    final categoryCounts = <String, int>{};
    for (final question in questions) {
      categoryCounts.update(
        question.category,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    if (questions.length != 180 ||
        questions.map((question) => question.id).toSet().length != 180 ||
        categoryCounts.length != 6 ||
        categoryCounts.values.any((count) => count != 30)) {
      throw const FormatException('El banco de preguntas está incompleto.');
    }
    return questions;
  }
}
