import 'package:flutter_test/flutter_test.dart';
import 'package:agridigitale/screens/weather/models/bulletin_meteo.dart';
import 'package:agridigitale/services/meteo_service.dart';

void main() {
  group('PrevisionJour & Gestion Week-end (Samedi et Dimanche)', () {
    test('PrevisionJour identifie correctement le week-end pour samedi et dimanche', () {
      // 2026-11-20 = Vendredi (weekday = 5)
      final vendredi = PrevisionJour(
        date: DateTime(2026, 11, 20),
        tempMin: 23.0,
        tempMax: 33.0,
        weatherCode: 0,
        condition: 'Ensoleillé',
        icone: 'soleil',
      );

      // 2026-11-21 = Samedi (weekday = 6)
      final samedi = PrevisionJour(
        date: DateTime(2026, 11, 21),
        tempMin: 22.0,
        tempMax: 32.5,
        weatherCode: 1,
        condition: 'Éclaircies',
        icone: 'eclaircie',
      );

      // 2026-11-22 = Dimanche (weekday = 7)
      final dimanche = PrevisionJour(
        date: DateTime(2026, 11, 22),
        tempMin: 22.5,
        tempMax: 33.0,
        weatherCode: 2,
        condition: 'Passages nuageux',
        icone: 'nuage',
      );

      expect(vendredi.estWeekEnd, isFalse);
      expect(samedi.estWeekEnd, isTrue);
      expect(dimanche.estWeekEnd, isTrue);

      expect(vendredi.nomJourCourt, 'Ven');
      expect(samedi.nomJourCourt, 'Sam');
      expect(dimanche.nomJourCourt, 'Dim');

      expect(vendredi.nomJourComplet, 'Vendredi');
      expect(samedi.nomJourComplet, 'Samedi');
      expect(dimanche.nomJourComplet, 'Dimanche');
    });

    test('PrevisionJour serialization toMap et fromMap', () {
      final prev = PrevisionJour(
        date: DateTime(2026, 11, 21, 12, 0),
        tempMin: 22.4,
        tempMax: 34.2,
        weatherCode: 95,
        condition: 'Orages',
        icone: 'orage',
        probabilitePluie: 65,
        pluieMm: 12.5,
      );

      final map = prev.toMap();
      final restored = PrevisionJour.fromMap(map);

      expect(restored.tempMin, 22.4);
      expect(restored.tempMax, 34.2);
      expect(restored.weatherCode, 95);
      expect(restored.condition, 'Orages');
      expect(restored.icone, 'orage');
      expect(restored.probabilitePluie, 65);
      expect(restored.pluieMm, 12.5);
      expect(restored.estWeekEnd, isTrue);
    });

    test('MeteoService.genererPrevisionsFallback couvre 7 jours dont samedi et dimanche', () {
      final previsions = MeteoService.genererPrevisionsFallback();

      expect(previsions.length, 7);

      final aSamedi = previsions.any((p) => p.date.weekday == DateTime.saturday);
      final aDimanche = previsions.any((p) => p.date.weekday == DateTime.sunday);

      expect(aSamedi, isTrue, reason: 'Les prévisions sur 7 jours doivent obligatoirement contenir un samedi');
      expect(aDimanche, isTrue, reason: 'Les prévisions sur 7 jours doivent obligatoirement contenir un dimanche');
    });

    test('BulletinMeteo conserve dateBulletinOfficiel et previsionsSemaine lors de sauvegarde SQLite', () {
      final maintenant = DateTime.now();
      final dateOfficielle = DateTime(2026, 11, 20); // Vendredi

      final prevSamedi = PrevisionJour(
        date: DateTime(2026, 11, 21),
        tempMin: 23,
        tempMax: 34,
        weatherCode: 0,
        condition: 'Ensoleillé',
        icone: 'soleil',
      );
      final prevDimanche = PrevisionJour(
        date: DateTime(2026, 11, 22),
        tempMin: 22,
        tempMax: 33,
        weatherCode: 1,
        condition: 'Éclaircies',
        icone: 'eclaircie',
      );

      final bulletin = BulletinMeteo(
        id: 'test_bulletin',
        date: maintenant,
        dateBulletinOfficiel: dateOfficielle,
        titre: 'Météo Togo',
        description: 'Bulletin officiel',
        resumeMatin: 'Matinée calme',
        resumeApresMidi: 'Après-midi chaud',
        resumeNuit: 'Nuit douce',
        tempMin: 22,
        tempMax: 34,
        conseilAgricole: 'Conseil',
        imageUrl: 'https://exemple.com/photo.jpg',
        regions: BulletinMeteo.regionsParDefaut,
        previsionsSemaine: [prevSamedi, prevDimanche],
      );

      final dbMap = bulletin.toDbMap();
      expect(dbMap['dateBulletinOfficiel'], dateOfficielle.toIso8601String());
      expect(dbMap['previsionsJson'], contains('2026-11-21'));

      final restored = BulletinMeteo.fromDbRow(dbMap);
      expect(restored.dateBulletinOfficiel?.day, dateOfficielle.day);
      expect(restored.previsionsSemaine.length, 2);
      expect(restored.previsionsSemaine.first.nomJourComplet, 'Samedi');
      expect(restored.previsionsSemaine.last.nomJourComplet, 'Dimanche');
      expect(restored.previsionsSemaine.first.estWeekEnd, isTrue);
      expect(restored.previsionsSemaine.last.estWeekEnd, isTrue);
    });
  });
}
