// Service QuizService unifié et connecté à QuizGameService
import 'package:flutter/material.dart';
import 'quiz_game_service.dart';

class QuizService {
  static final QuizService _instance = QuizService._internal();
  factory QuizService() => _instance;
  QuizService._internal();

  final QuizGameService _gameService = QuizGameService();

  ValueNotifier<int> get changeNotifier => _gameService.changeNotifier;

  Future<int> getStreakJours() => _gameService.getStreakJours();
  Future<int> getTotalGrains() => _gameService.getTotalGrains();
  Future<void> modifierGrains(int delta) => _gameService.modifierGrains(delta);
  Future<int> getTotalGemmes() => _gameService.getTotalGemmes();
  Future<void> modifierGemmes(int delta) => _gameService.modifierGemmes(delta);
}
