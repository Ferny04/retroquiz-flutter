import 'package:flutter/material.dart';

const pointsPerCorrectAnswer = 100;

class World {
  const World({
    required this.id,
    required this.order,
    required this.name,
    required this.icon,
    required this.questionCount,
    required this.requiredPoints,
    this.isPlayable = false,
    this.accent = Colors.orangeAccent,
    this.surface = const Color(0xFF202338),
  });

  final String id;
  final int order;
  final String name;
  final IconData icon;
  final int questionCount;
  final int requiredPoints;
  final bool isPlayable;
  final Color accent;
  final Color surface;

  int get maxScore => questionCount * pointsPerCorrectAnswer;
}

const volcanicWorld = World(
  id: 'volcanic',
  order: 1,
  name: 'Planeta Volcánico',
  icon: Icons.local_fire_department,
  questionCount: 10,
  requiredPoints: 0,
  isPlayable: true,
  surface: Color(0xFF432D32),
);

const worlds = [
  volcanicWorld,
  World(
    id: 'rainbow',
    order: 2,
    name: 'Reino Arcoíris',
    icon: Icons.looks,
    questionCount: 10,
    requiredPoints: 700,
    isPlayable: true,
  ),
  World(
    id: 'glacial',
    order: 3,
    name: 'Planeta Glacial',
    icon: Icons.ac_unit,
    questionCount: 10,
    requiredPoints: 1500,
    isPlayable: true,
    accent: Colors.lightBlueAccent,
    surface: Color(0xFF203747),
  ),
  World(
    id: 'cosmic',
    order: 4,
    name: 'Selva Cósmica',
    icon: Icons.forest,
    questionCount: 10,
    requiredPoints: 2300,
    isPlayable: true,
    accent: Colors.lightGreenAccent,
    surface: Color(0xFF253B34),
  ),
  World(
    id: 'neon',
    order: 5,
    name: 'Ciudad Neón',
    icon: Icons.location_city,
    questionCount: 10,
    requiredPoints: 3200,
    isPlayable: true,
    accent: Color(0xFFFF8BE7),
    surface: Color(0xFF38234D),
  ),
  World(
    id: 'core',
    order: 6,
    name: 'Núcleo del Universo',
    icon: Icons.auto_awesome,
    questionCount: 20,
    requiredPoints: 4200,
    isPlayable: true,
    accent: Color(0xFFFFD980),
    surface: Color(0xFF26254E),
  ),
];
