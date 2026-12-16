import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agridigitale/screens/weather/models/carte_togo.dart';
import 'package:agridigitale/screens/weather/models/meteo_locale.dart';

Temps _actuel(int code, double mm, double nuages, {bool jour = true, double? t, double? rosee}) =>
    Temps.actuel(code: code, pluieMm: mm, nuages: nuages, jour: jour, temperature: t, pointRosee: rosee);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Temps affiché', () {
    test('0,1 mm de bruine annoncé à Lomé ne s\'affiche plus comme pluie', () {
      expect(_actuel(51, 0.1, 30), Temps.eclaircie);
    });

    test('une vraie pluie et un orage restent signalés', () {
      expect(_actuel(53, 0.4, 90), Temps.bruine);
      expect(_actuel(63, 2, 100), Temps.pluie);
      expect(_actuel(95, 0, 100), Temps.orage);
    });

    test('nuit, brume et rosée', () {
      expect(_actuel(0, 0, 5, jour: false), Temps.nuit);
      expect(_actuel(45, 0, 100), Temps.brume);
      expect(_actuel(0, 0, 5, jour: false, t: 22, rosee: 21.5), Temps.rosee);
    });

    test('un jour n\'est pluvieux que si la pluie est probable', () {
      Temps jour(int prob) => Temps.journee(code: 53, pluieMm: 1.5, probabilite: prob, nuages: 10);
      expect(jour(94), Temps.bruine);
      expect(jour(20), Temps.soleil);
    });
  });

  test('chaque temps a son animation embarquée', () async {
    for (final t in Temps.values) {
      expect((await rootBundle.load(t.animation)).lengthInBytes, greaterThan(0), reason: t.name);
    }
  });

  test('la carte embarquée situe chaque chef-lieu dans sa préfecture', () async {
    final carte = await CarteTogo.charger();
    expect(carte.prefectures, hasLength(37));
    for (final p in carte.prefectures) {
      expect(carte.prefectureEn(CarteTogo.projeter(p.lat, p.lon))?.nom, p.nom);
    }
    expect(carte.prefectureEn(CarteTogo.projeter(5.60, -0.19)), isNull, reason: 'Accra est hors du Togo');
  });
}
