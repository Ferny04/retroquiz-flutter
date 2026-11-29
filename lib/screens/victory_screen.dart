import 'package:flutter/material.dart';

import '../models/world.dart';

class VictoryScreen extends StatelessWidget {
  const VictoryScreen({
    super.key,
    required this.coreScore,
    required this.totalScore,
  });

  final int coreScore;
  final int totalScore;

  @override
  Widget build(BuildContext context) {
    final core = worlds.last;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Victoria')),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.48),
            radius: 1,
            colors: [core.surface, theme.scaffoldBackgroundColor],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 58,
                        backgroundColor: core.surface,
                        child: Icon(
                          Icons.emoji_events_outlined,
                          color: core.accent,
                          size: 62,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Polímata',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: core.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '¡Has conquistado el universo del saber!',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Aventura completada',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Card(
                      color: core.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: DefaultTextStyle.merge(
                          style: const TextStyle(color: Colors.white),
                          child: Column(
                            children: [
                              Text('Puntuación del Núcleo: $coreScore'),
                              const SizedBox(height: 8),
                              Text(
                                'Puntuación acumulada: $totalScore',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(context, true),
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
