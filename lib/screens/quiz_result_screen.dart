import 'package:flutter/material.dart';

import '../models/quiz_mode.dart';
import '../models/world.dart';
import '../models/world_progress.dart';
import '../services/progress_service.dart';
import 'victory_screen.dart';

class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({
    super.key,
    required this.world,
    required this.correctAnswers,
    required this.totalQuestions,
    this.mode = QuizMode.demo,
    this.userId,
    this.progressService = const UnavailableProgressService(),
  });

  final World world;
  final int correctAnswers;
  final int totalQuestions;
  final QuizMode mode;
  final String? userId;
  final ProgressService progressService;

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  bool _saving = false;
  ProgressUpdate? _saved;
  String? _error;
  bool _openingVictory = false;
  bool _victoryLoadFailed = false;

  int get _score => widget.correctAnswers * pointsPerCorrectAnswer;
  bool get _isReview => widget.mode == QuizMode.review;
  bool get _canOpenVictory =>
      widget.mode == QuizMode.adventure &&
      widget.world.id == worlds.last.id &&
      _saved?.progress.completed == true;

  @override
  void initState() {
    super.initState();
    _saveProgress();
  }

  Future<void> _saveProgress() async {
    if (widget.mode != QuizMode.adventure || _saving || _saved != null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.userId == null ||
          widget.totalQuestions != widget.world.questionCount ||
          widget.correctAnswers < 0 ||
          widget.correctAnswers > widget.totalQuestions) {
        throw StateError('Se necesita una partida completa con sesión.');
      }
      final update = await widget.progressService.saveProgress(
        world: widget.world,
        userId: widget.userId!,
        score: _score,
      );
      if (!mounted) return;
      setState(() => _saved = update);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = 'No se pudo guardar el progreso. Revisa tu conexión y sesión, y reintenta antes de salir.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openVictory() async {
    if (!_canOpenVictory || _saving || _openingVictory) return;
    setState(() {
      _openingVictory = true;
      _victoryLoadFailed = false;
    });
    try {
      final service = widget.progressService;
      final progress = await service.loadProgress();
      if (!mounted) return;
      if (service.currentUserId != widget.userId ||
          !progress.isAdventureCompleted) {
        throw StateError(
          'No se pudo confirmar la finalización de la aventura.',
        );
      }
      final returnToMap = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              VictoryScreen(coreScore: _score, totalScore: progress.totalScore),
        ),
      );
      if (mounted && returnToMap == true) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _victoryLoadFailed = true);
    } finally {
      if (mounted) setState(() => _openingVictory = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final saved = _saved;
    return PopScope(
      canPop: !_saving && !_openingVictory,
      child: Scaffold(
        appBar: AppBar(title: const Text('Resultado')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(world.icon, color: world.accent, size: 80),
                    const SizedBox(height: 16),
                    Text(
                      _isReview
                          ? '¡Repaso completado!'
                          : '¡Expedición completada!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(world.name, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    Card(
                      color: world.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Text('Correctas: ${widget.correctAnswers}'),
                            const SizedBox(height: 12),
                            Text(
                              'Total de preguntas: ${widget.totalQuestions}',
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Incorrectas: ${widget.totalQuestions - widget.correctAnswers}',
                            ),
                            if (!_isReview) ...[
                              const SizedBox(height: 20),
                              Text(
                                'Puntuación total: $_score',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 24,
                                  color: world.accent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_isReview) ...[
                      const Text('El repaso no modifica tu progreso.'),
                      TextButton.icon(
                        onPressed: () => Navigator.pop(context, true),
                        icon: const Icon(Icons.replay),
                        label: const Text('Repasar de nuevo'),
                      ),
                    ],
                    if (widget.mode == QuizMode.demo)
                      const Text('Demostración: el progreso no se guarda.'),
                    if (_saving) const Text('Guardando progreso…'),
                    if (saved != null) ...[
                      const Text('Progreso guardado.'),
                      Text(
                        'Récord anterior: ${saved.previousBestScore ?? '—'}',
                      ),
                      Text('Récord guardado: ${saved.progress.bestScore}'),
                    ],
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.amberAccent),
                      ),
                      TextButton(
                        onPressed: _saveProgress,
                        child: const Text('Reintentar guardado'),
                      ),
                      const Text(
                        'Si sales ahora, este resultado no se conservará para reintentar.',
                      ),
                    ],
                    if (_canOpenVictory) ...[
                      if (_openingVictory)
                        const Text('Consultando puntuación acumulada…'),
                      if (_victoryLoadFailed)
                        const Text(
                          'El resultado está guardado. No se pudo cargar la '
                          'puntuación acumulada. Reintenta para ver la victoria.',
                          style: TextStyle(color: Colors.amberAccent),
                        ),
                      FilledButton.icon(
                        onPressed: _saving || _openingVictory
                            ? null
                            : _openVictory,
                        icon: const Icon(Icons.emoji_events_outlined),
                        label: Text(
                          _victoryLoadFailed
                              ? 'Reintentar carga de victoria'
                              : 'Ver victoria',
                        ),
                      ),
                    ],
                    FilledButton.icon(
                      onPressed: _saving || _openingVictory
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.public),
                      label: const Text('Volver al mapa'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
