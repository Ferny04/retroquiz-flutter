import 'dart:async';

import 'package:flutter/material.dart';

import '../data/questions_data.dart';
import '../models/question.dart';
import '../models/quiz_mode.dart';
import '../models/world.dart';
import '../models/world_progress.dart';
import '../services/progress_service.dart';
import '../services/question_service.dart';
import '../services/seen_questions_store.dart';
import 'quiz_result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.world,
    bool isDemo = true,
    this.progressService = const UnavailableProgressService(),
    this.questionService,
  }) : _reviewUserId = null,
       mode = isDemo ? QuizMode.demo : QuizMode.adventure;

  QuizScreen.review({
    super.key,
    required ReviewAccess access,
    required this.progressService,
    required QuestionService this.questionService,
  }) : world = access.world,
       _reviewUserId = access.userId,
       mode = QuizMode.review;

  final World world;
  final String? _reviewUserId;
  final QuizMode mode;
  final ProgressService progressService;
  final QuestionService? questionService;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<Question>? _questions;
  bool _questionLoadFailed = false;
  int _questionIndex = 0;
  int _correctAnswers = 0;
  int? _selectedAnswer;
  String? _userId;
  bool _finished = false;
  bool _loadingQuestions = false;
  static const _seenQuestions = SeenQuestionsStore();

  bool get _isReview => widget.mode == QuizMode.review;
  bool get _reviewSessionChanged =>
      _isReview && widget.progressService.activeUserId != _userId;

  @override
  void initState() {
    super.initState();
    _userId = switch (widget.mode) {
      QuizMode.demo => null,
      QuizMode.adventure => widget.progressService.currentUserId,
      QuizMode.review => widget._reviewUserId,
    };
    final service = widget.questionService;
    if (widget.mode == QuizMode.demo || service == null) {
      _questions = selectGameQuestions(count: widget.world.questionCount);
      _rememberCurrentQuestion();
    } else {
      _loadQuestions(service);
    }
  }

  Future<void> _loadQuestions(QuestionService service) async {
    if (_loadingQuestions || _reviewSessionChanged) return;
    _loadingQuestions = true;
    if (_questionLoadFailed || _questions != null) {
      setState(() {
        _questionLoadFailed = false;
        _questions = null;
        _questionIndex = 0;
        _correctAnswers = 0;
        _selectedAnswer = null;
        _finished = false;
      });
    }
    try {
      final bank = await service.loadQuestions();
      if (!mounted || ModalRoute.of(context)?.isActive == false) return;
      final seen = _isReview ? await _seenQuestions.load(_userId!) : <String>{};
      if (!mounted || ModalRoute.of(context)?.isActive == false) return;
      if (_reviewSessionChanged) {
        setState(() => _questionLoadFailed = true);
        return;
      }
      final questions = selectGameQuestions(
        count: widget.world.questionCount,
        bank: bank,
        seenQuestionIds: seen,
      );
      setState(() => _questions = questions);
      _rememberCurrentQuestion();
    } catch (_) {
      if (mounted) setState(() => _questionLoadFailed = true);
    } finally {
      _loadingQuestions = false;
    }
  }

  void _rememberCurrentQuestion() {
    final userId = _userId;
    if (userId != null && widget.progressService.activeUserId == userId) {
      unawaited(_seenQuestions.record(userId, _questions![_questionIndex].id));
    }
  }

  void _answer(int index) {
    // También protege contra dos toques antes de reconstruir la pantalla.
    if (_selectedAnswer != null || _finished) return;
    if (_reviewSessionChanged) {
      setState(() {});
      return;
    }
    setState(() {
      _selectedAnswer = index;
      if (index == _questions![_questionIndex].correctAnswerIndex) {
        _correctAnswers++;
      }
    });
  }

  Future<void> _nextQuestion() async {
    if (_selectedAnswer == null || _finished) return;
    if (_reviewSessionChanged) {
      setState(() {});
      return;
    }
    final questions = _questions!;
    if (_questionIndex == questions.length - 1) {
      _finished = true;
      // Espera el resultado antes de cerrar la partida y recargar el mapa.
      final repeatReview = await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (context) => QuizResultScreen(
            world: widget.world,
            correctAnswers: _correctAnswers,
            totalQuestions: questions.length,
            mode: widget.mode,
            userId: _isReview ? null : _userId,
            progressService: _isReview
                ? const UnavailableProgressService()
                : widget.progressService,
          ),
        ),
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (_isReview && repeatReview == true && !_reviewSessionChanged) {
        await _loadQuestions(widget.questionService!);
      } else {
        Navigator.pop(context);
      }
      return;
    }
    setState(() {
      _questionIndex++;
      _selectedAnswer = null;
    });
    _rememberCurrentQuestion();
  }

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final questions = _questions;
    if (_reviewSessionChanged) {
      return Scaffold(
        appBar: AppBar(title: Text(world.name)),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text('Inicia sesión de nuevo para repasar este mundo.'),
          ),
        ),
      );
    }
    if (questions == null) {
      return Scaffold(
        appBar: AppBar(title: Text(world.name)),
        body: Center(
          child: _questionLoadFailed
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'No se pudieron cargar las preguntas. Revisa tu conexión.',
                      ),
                      TextButton(
                        onPressed: () {
                          if (_questionLoadFailed) {
                            _loadQuestions(widget.questionService!);
                          }
                        },
                        child: const Text('Reintentar carga'),
                      ),
                    ],
                  ),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final question = questions[_questionIndex];
    final answered = _selectedAnswer != null;
    final correct = _selectedAnswer == question.correctAnswerIndex;

    return Scaffold(
      appBar: AppBar(title: Text(world.name)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              key: ValueKey(question.id),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(world.icon, color: world.accent, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Pregunta ${_questionIndex + 1} de ${questions.length}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (_questionIndex + 1) / questions.length,
                    color: world.accent,
                    backgroundColor: world.surface,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isReview
                        ? 'MODO REPASO — Sin puntos adicionales'
                        : 'Puntos: ${_correctAnswers * pointsPerCorrectAnswer}',
                    style: TextStyle(color: world.accent),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: world.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            question.category,
                            style: TextStyle(color: world.accent),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            question.text,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (int i = 0; i < question.options.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: OutlinedButton(
                        key: ValueKey('answer_$i'),
                        onPressed: answered ? null : () => _answer(i),
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.all(16),
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white,
                          backgroundColor:
                              answered && i == question.correctAnswerIndex
                              ? const Color(0xFF1B5E20)
                              : answered && i == _selectedAnswer
                              ? const Color(0xFF8E2424)
                              : const Color(0xFF202338),
                        ),
                        child: Text(
                          '${String.fromCharCode(65 + i)}) ${question.options[i]}',
                        ),
                      ),
                    ),
                  if (answered) ...[
                    Semantics(
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            correct ? '¡Correcto!' : '¡Incorrecto!',
                            style: TextStyle(
                              color: correct
                                  ? Colors.greenAccent
                                  : Colors.redAccent,
                              fontSize: 18,
                            ),
                          ),
                          if (correct) const SizedBox(height: 8),
                          if (correct && !_isReview)
                            // Se crea al acertar y no se reinicia al reconstruir.
                            TweenAnimationBuilder<double>(
                              key: ValueKey('points_${question.id}'),
                              tween: Tween<double>(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 300),
                              child: const Text(
                                '+$pointsPerCorrectAnswer puntos',
                                style: TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              builder: (context, value, child) => Opacity(
                                opacity: value,
                                child: Transform.scale(
                                  scale: 0.8 + 0.2 * value,
                                  alignment: Alignment.centerLeft,
                                  child: child,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _nextQuestion,
                      style: FilledButton.styleFrom(
                        backgroundColor: world.accent,
                        foregroundColor: const Color(0xFF101329),
                      ),
                      child: Text(
                        _questionIndex == questions.length - 1
                            ? 'Ver resultado'
                            : 'Avanzar',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
