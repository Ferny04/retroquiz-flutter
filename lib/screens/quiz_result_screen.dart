import 'package:flutter/material.dart';

import '../models/world.dart';
import '../models/world_progress.dart';
import '../services/progress_service.dart';

class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({
    super.key,
    required this.world,
    required this.correctAnswers,
    required this.totalQuestions,
    this.isDemo = true,
    this.userId,
    this.progressService = const UnavailableProgressService(),
  });

  final World world;
  final int correctAnswers;
  final int totalQuestions;
  final bool isDemo;
  final String? userId;
  final ProgressService progressService;

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  bool _saving = false;
  ProgressUpdate? _saved;
  String? _error;

  int get _score => widget.correctAnswers * pointsPerCorrectAnswer;

  @override
  void initState() {
    super.initState();
    _saveProgress();
  }

  Future<void> _saveProgress() async {
    if (widget.isDemo || _saving || _saved != null) return;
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

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final saved = _saved;
    return PopScope(
      canPop: !_saving,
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
                    const Text(
                      '¡Expedición completada!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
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
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (widget.isDemo)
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
                    FilledButton.icon(
                      onPressed: _saving ? null : () => Navigator.pop(context),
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
