import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agridigitale/core/suggestions_recherche.dart';
import 'package:agridigitale/screens/home/search_screen.dart';

void main() {
  test('complète les mots des titres, sans tenir compte des accents', () {
    const titres = ['Le maïs au Togo', 'Prix du maïs', 'Marché de Lomé', 'Les tomates'];
    expect(completer('ma', titres), ['maïs', 'marché']);
    expect(completer('tomates', titres), isEmpty);
    expect(completer('m', titres), isEmpty);
  });

  testWidgets('l\'historique s\'affiche et une recherche peut être retirée', (tester) async {
    SharedPreferences.setMockInitialValues({
      'recherche_articles_historique': ['maïs', 'cacao'],
    });
    await tester.pumpWidget(const MaterialApp(home: SearchScreen()));
    await tester.pump();
    expect(find.text('maïs'), findsOneWidget);
    await tester.tap(find.byTooltip('Supprimer de l\'historique').first);
    await tester.pump();
    expect(find.text('maïs'), findsNothing);
    expect(find.text('cacao'), findsOneWidget);
  });
}
