import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agridigitale/models/quiz_game_models.dart';
import 'package:agridigitale/screens/quiz/quiz_roadmap_screen.dart';

void main() {
  testWidgets('QuizRoadmapScreen compiles and mounts properly', (WidgetTester tester) async {
    final cultureTomate = CultureSpeculation.toutes.firstWhere((c) => c.id == 'tomate');

    await tester.pumpWidget(
      MaterialApp(
        home: QuizRoadmapScreen(culture: cultureTomate),
      ),
    );

    // Initial pump (FutureBuilder loading)
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
