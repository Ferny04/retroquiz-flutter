class Question {
  const Question({
    required this.id,
    required this.category,
    required this.text,
    required this.options,
    required this.correctAnswerIndex,
  });

  final String id;
  final String category;
  final String text;
  final List<String> options;
  final int correctAnswerIndex;

  factory Question.fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String,
    category: json['category'] as String,
    text: json['question_text'] as String,
    options: List<String>.unmodifiable(json['options'] as List),
    correctAnswerIndex: json['correct_answer_index'] as int,
  );
}
