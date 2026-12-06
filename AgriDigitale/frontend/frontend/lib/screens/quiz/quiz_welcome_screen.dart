import 'package:flutter/material.dart';
import 'quiz_hub_screen.dart';

/// Point d'entrée du module Jeux / Quiz connecté à l'onglet "Jeux" (Index 4)
/// de la barre de navigation principale de l'application AgriDigitale.
class QuizWelcomeScreen extends StatefulWidget {
  const QuizWelcomeScreen({super.key});

  @override
  State<QuizWelcomeScreen> createState() => QuizWelcomeScreenState();
}

class QuizWelcomeScreenState extends State<QuizWelcomeScreen> {
  final GlobalKey<QuizHubScreenState> _hubKey = GlobalKey<QuizHubScreenState>();

  /// Rejoue l'actualisation chaque fois qu'on clique sur l'onglet Jeux
  void rejouerAnimationEntree() {
    _hubKey.currentState?.recharger();
  }

  @override
  Widget build(BuildContext context) {
    return QuizHubScreen(key: _hubKey);
  }
}
