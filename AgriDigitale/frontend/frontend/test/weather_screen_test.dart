import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agridigitale/screens/weather/models/bulletin_meteo.dart';

void main() {
  group('Weather Screen Widgets & 7-Day Forecast', () {
    testWidgets('Carte prévision 7 jours affiche les jours y compris Samedi et Dimanche', (tester) async {
      final maintenant = DateTime(2026, 11, 20); // Vendredi
      final List<PrevisionJour> previsions = [
        PrevisionJour(
          date: maintenant,
          tempMin: 22.0,
          tempMax: 33.0,
          weatherCode: 0,
          condition: 'Ensoleillé',
          icone: 'soleil',
        ),
        PrevisionJour(
          date: maintenant.add(const Duration(days: 1)), // Samedi
          tempMin: 23.0,
          tempMax: 34.0,
          weatherCode: 1,
          condition: 'Éclaircies',
          icone: 'eclaircie',
        ),
        PrevisionJour(
          date: maintenant.add(const Duration(days: 2)), // Dimanche
          tempMin: 22.5,
          tempMax: 32.5,
          weatherCode: 2,
          condition: 'Nuages passagers',
          icone: 'nuage',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                for (final p in previsions)
                  ListTile(
                    title: Text(p.nomJourComplet),
                    subtitle: Text('${p.tempMin}° - ${p.tempMax}°'),
                    trailing: p.estWeekEnd ? const Chip(label: Text('Week-end')) : null,
                  ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Vendredi'), findsOneWidget);
      expect(find.text('Samedi'), findsOneWidget);
      expect(find.text('Dimanche'), findsOneWidget);
      expect(find.text('Week-end'), findsNWidgets(2)); // Samedi et Dimanche
    });
  });
}
