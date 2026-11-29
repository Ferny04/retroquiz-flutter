import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/avatar_service.dart';
import '../services/progress_service.dart';
import '../services/question_service.dart';
import 'login_screen.dart';
import 'world_map_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    this.authService = const UnavailableAuthService(),
    this.progressService = const UnavailableProgressService(),
    this.questionService,
    this.avatarService,
  });

  final AuthService authService;
  final ProgressService progressService;
  final QuestionService? questionService;
  final AvatarService? avatarService;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _checkingSession = false;

  Future<void> _startAdventure() async {
    if (_checkingSession) return;
    setState(() => _checkingSession = true);
    final authenticated = await widget.authService.resumeSession();
    if (!mounted) return;
    setState(() => _checkingSession = false);
    if (ModalRoute.of(context)?.isCurrent == false) return;

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => authenticated
            ? WorldMapScreen(
                isDemo: false,
                authService: widget.authService,
                progressService: widget.progressService,
                questionService: widget.questionService,
                avatarService: widget.avatarService,
              )
            : LoginScreen(
                authService: widget.authService,
                progressService: widget.progressService,
                questionService: widget.questionService,
                avatarService: widget.avatarService,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF101329), Color(0xFF36235E)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 18),
                      Icon(Icons.auto_awesome, color: Colors.white70),
                      Icon(Icons.star, color: Colors.amber, size: 14),
                    ],
                  ),
                  const SizedBox(height: 32),
                  const Icon(
                    Icons.rocket_launch,
                    size: 110,
                    color: Colors.deepPurpleAccent,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'RetroQuiz',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'Aventura Multiverso',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, color: Colors.amberAccent),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Un viaje de conocimiento entre estrellas y mundos.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  if (widget.authService.configurationMessage != null) ...[
                    Text(
                      widget.authService.configurationMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.amberAccent),
                    ),
                    const SizedBox(height: 16),
                  ],
                  FilledButton.icon(
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(
                      _checkingSession
                          ? 'Comprobando sesión…'
                          : 'Comenzar aventura',
                    ),
                    onPressed: _checkingSession ? null : _startAdventure,
                  ),
                  TextButton(
                    onPressed: _checkingSession
                        ? null
                        : () => Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const WorldMapScreen(),
                            ),
                          ),
                    child: const Text('Vista previa de mundos'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
