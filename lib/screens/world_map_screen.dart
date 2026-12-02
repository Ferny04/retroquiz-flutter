import 'package:flutter/material.dart';

import '../models/quiz_mode.dart';
import '../models/world.dart';
import '../models/world_progress.dart';
import '../services/auth_service.dart';
import '../services/avatar_service.dart';
import '../services/progress_service.dart';
import '../services/question_service.dart';
import '../widgets/player_avatar_button.dart';
import 'quiz_screen.dart';

class WorldMapScreen extends StatefulWidget {
  const WorldMapScreen({
    super.key,
    this.isDemo = true,
    this.authService,
    this.progressService = const UnavailableProgressService(),
    this.questionService,
    this.avatarService,
  });

  final bool isDemo;
  final AuthService? authService;
  final ProgressService progressService;
  final QuestionService? questionService;
  final AvatarService? avatarService;

  @override
  State<WorldMapScreen> createState() => _WorldMapScreenState();
}

class _WorldMapScreenState extends State<WorldMapScreen> {
  PlayerProgress? _progress;
  bool _loading = false;
  bool _signingOut = false;
  bool _openingWorld = false;
  String? _error;

  bool _isUnlocked(World world) =>
      world.order == 1 ||
      (!widget.isDemo && _progress?.isUnlocked(world) == true);

  ReviewAccess? _reviewAccess(World world) {
    if (widget.isDemo || widget.questionService == null) return null;
    return _progress?.reviewAccess(world, widget.progressService.activeUserId);
  }

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    if (widget.isDemo || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _progress = null;
    });
    try {
      final progress = await widget.progressService.loadProgress();
      if (!mounted) return;
      setState(() => _progress = progress);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error =
            'No se pudo cargar el progreso. Revisa tu conexión y reintenta.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openWorld(World world, {QuizMode? mode}) async {
    if (_loading || _signingOut || _openingWorld || !_isUnlocked(world)) return;
    if (!world.isPlayable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${world.name} desbloqueado · Próximamente')),
      );
      return;
    }
    final review = mode == QuizMode.review;
    final access = review ? _reviewAccess(world) : null;
    if (review && access == null) {
      setState(() {});
      return;
    }
    _openingWorld = true;
    try {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) => access == null
              ? QuizScreen(
                  world: world,
                  isDemo: widget.isDemo,
                  progressService: widget.progressService,
                  questionService: widget.questionService,
                )
              : QuizScreen.review(
                  access: access,
                  progressService: widget.progressService,
                  questionService: widget.questionService!,
                ),
        ),
      );
      if (mounted && !review) await _loadProgress();
      if (mounted && review) setState(() {});
    } finally {
      _openingWorld = false;
    }
  }

  Future<void> _signOut(AuthService auth) async {
    if (_signingOut || _openingWorld) return;
    setState(() => _signingOut = true);
    try {
      await auth.signOut();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cerrar sesión. Reintenta.')),
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  String _worldStatus(World world, bool unlocked, WorldProgress? progress) {
    if (!unlocked) {
      return world.isPlayable ? 'Bloqueado' : 'Bloqueado · Próximamente';
    }
    if (progress?.completed == true) return 'Completado';
    if (!world.isPlayable) return 'Desbloqueado · Próximamente';
    return world.order == 1 ? 'Disponible' : 'Desbloqueado';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final nextWorld = worlds.where((world) => !_isUnlocked(world)).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de mundos'),
        actions: [
          if (widget.avatarService case final service? when !widget.isDemo)
            PlayerAvatarButton(service: service),
          if (widget.authService case final auth? when !widget.isDemo)
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _signingOut ? null : () => _signOut(auth),
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ScrollConfiguration(
              // Material 3 estira el contenido al sobrepasar los extremos en
              // Android. Desactiva solo ese efecto, sin cambiar el scroll.
              behavior: ScrollConfiguration.of(context)
                  .copyWith(overscroll: false),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (widget.isDemo) ...[
                    const Text(
                      'Demostración · Sin sesión de usuario. El progreso no se guarda.',
                      style: TextStyle(color: Colors.amberAccent),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text(
                    'Explora el multiverso',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (progress != null) ...[
                    Text('Puntuación acumulada: ${progress.totalScore}'),
                    if (progress.isAdventureCompleted)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Chip(
                          avatar: Icon(
                            Icons.emoji_events_outlined,
                            color: worlds.last.accent,
                          ),
                          label: const Text('Polímata'),
                        ),
                      ),
                    if (nextWorld != null) ...[
                      Text(
                        '${nextWorld.name}: faltan ${progress.pointsUntil(nextWorld)} puntos.',
                      ),
                      if (!progress.previousWorldCompleted(nextWorld))
                        Text('Completa ${worlds[nextWorld.order - 2].name}.'),
                    ],
                  ],
                  if (_loading) const LinearProgressIndicator(),
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.amberAccent),
                    ),
                    TextButton(
                      onPressed: _loadProgress,
                      child: const Text('Reintentar carga'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  for (final world in worlds) _buildWorld(world, progress),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorld(World world, PlayerProgress? progress) {
    final unlocked = _isUnlocked(world);
    final record = progress?.byWorld[world.id];
    final accent = unlocked ? world.accent : Colors.white38;
    final canOpen = !_loading && !_signingOut && unlocked;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: world.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: world.order == 1 ? world.accent : Colors.white24,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: canOpen ? () => _openWorld(world) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(world.icon, size: 36, color: accent),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${world.order}. ${world.name}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${world.questionCount} preguntas'),
                    Text(
                      _worldStatus(world, unlocked, record),
                      style: TextStyle(
                        color: unlocked ? world.accent : Colors.white54,
                      ),
                    ),
                    if (progress != null && world.isPlayable)
                      Text('Mejor puntuación: ${record?.bestScore ?? '—'}'),
                    if (!widget.isDemo &&
                        unlocked &&
                        world.isPlayable &&
                        record?.completed == true)
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: canOpen ? () => _openWorld(world) : null,
                            child: const Text('Mejorar récord'),
                          ),
                          if (_reviewAccess(world) != null)
                            OutlinedButton(
                              onPressed: canOpen
                                  ? () =>
                                        _openWorld(world, mode: QuizMode.review)
                                  : null,
                              child: const Text('Repasar mundo'),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              Icon(unlocked ? Icons.lock_open : Icons.lock, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
