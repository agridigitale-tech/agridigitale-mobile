import 'bulletin_meteo.dart';

/// Types de temps affichés, avec leur libellé et leur animation.
enum Temps {
  soleil('Ciel dégagé', 'clear-day'),
  nuit('Nuit claire', 'clear-night'),
  eclaircie('Éclaircies', 'partly-cloudy-day'),
  nuitNuageuse('Nuit nuageuse', 'partly-cloudy-night'),
  nuage('Ciel couvert', 'overcast'),
  brume('Brume', 'fog-day'),
  brumeNuit('Brume nocturne', 'fog-night'),
  rosee('Rosée', 'raindrops'),
  vent('Vent fort', 'wind'),
  bruine('Bruine', 'drizzle'),
  pluie('Pluie', 'rain'),
  orage('Orage', 'thunderstorms-rain');

  const Temps(this.libelle, this._fichier);
  final String libelle;
  final String _fichier;

  String get animation => 'assets/lottie/meteo/$_fichier.json';
  bool get mouille => this == bruine || this == pluie || this == orage;

  /// En dessous, le modèle annonce des traces d'eau que personne ne ressent au sol.
  static const seuilPluieActuelleMm = 0.2; // sur 15 minutes
  static const seuilPluieJourMm = 1.0;

  static Temps actuel({
    required int code,
    required double pluieMm,
    required double nuages,
    required bool jour,
    double vent = 0,
    double? temperature,
    double? pointRosee,
  }) {
    if (code >= 95) return orage;
    if (code >= 51 && pluieMm >= seuilPluieActuelleMm) return code < 60 ? bruine : pluie;
    if (code == 45 || code == 48) return jour ? brume : brumeNuit;
    if (vent >= 35) return Temps.vent;
    // La rosée se dépose par nuit claire et calme, quand l'air atteint presque la saturation.
    final sature = temperature != null && pointRosee != null && temperature - pointRosee <= 1;
    if (!jour && sature && nuages < 50 && vent < 10) return rosee;
    return _selonNuages(nuages, jour);
  }

  static Temps journee({
    required int code,
    required double pluieMm,
    required int probabilite,
    required double nuages,
  }) {
    if (pluieMm >= seuilPluieJourMm && probabilite >= 40) {
      if (code >= 95) return orage;
      if (code >= 51) return code < 60 ? bruine : pluie;
    }
    if (code == 45 || code == 48) return brume;
    return _selonNuages(nuages, true);
  }

  static Temps _selonNuages(double nuages, bool jour) {
    if (nuages >= 85) return nuage;
    if (nuages >= 25) return jour ? eclaircie : nuitNuageuse;
    return jour ? soleil : nuit;
  }
}

double _nombre(dynamic v) => (v as num?)?.toDouble() ?? 0;

/// Météo du moment dans une préfecture.
class MeteoLocale {
  final Temps temps;
  final double temperature;
  final int humidite;
  final double vent;
  final bool jour;
  final DateTime heure;

  const MeteoLocale({
    required this.temps,
    required this.temperature,
    required this.humidite,
    required this.vent,
    required this.jour,
    required this.heure,
  });

  /// Lève une erreur si la température manque : mieux vaut « indisponible » qu'une valeur inventée.
  factory MeteoLocale.depuisOpenMeteo(Map<String, dynamic> c) {
    final temperature = (c['temperature_2m'] as num).toDouble();
    final jour = c['is_day'] == 1;
    final vent = _nombre(c['wind_speed_10m']);
    return MeteoLocale(
      temps: Temps.actuel(
        code: (c['weather_code'] as num).toInt(),
        pluieMm: _nombre(c['precipitation']),
        nuages: _nombre(c['cloud_cover']),
        jour: jour,
        vent: vent,
        temperature: temperature,
        pointRosee: (c['dew_point_2m'] as num?)?.toDouble(),
      ),
      temperature: temperature,
      humidite: _nombre(c['relative_humidity_2m']).round(),
      vent: vent,
      jour: jour,
      heure: DateTime.parse(c['time'] as String),
    );
  }
}

/// Prévisions et indicateurs agricoles de la préfecture choisie.
class DetailsMeteo {
  final List<PrevisionJour> jours;
  final double? humiditeSol; // % du volume de sol
  final double? indiceUv;
  final double? heuresSoleil;

  const DetailsMeteo({required this.jours, this.humiditeSol, this.indiceUv, this.heuresSoleil});

  factory DetailsMeteo.depuisOpenMeteo(Map<String, dynamic> json) {
    final d = json['daily'] as Map<String, dynamic>;
    final dates = d['time'] as List;
    double? premier(String cle) => ((d[cle] as List?)?.firstOrNull as num?)?.toDouble();
    final sol = (json['current'] as Map<String, dynamic>?)?['soil_moisture_3_to_9cm'] as num?;
    final soleil = premier('sunshine_duration');

    return DetailsMeteo(
      jours: [
        for (var i = 0; i < dates.length; i++)
          if (d['temperature_2m_max'][i] != null && d['temperature_2m_min'][i] != null) _jour(d, i),
      ],
      humiditeSol: sol == null ? null : sol * 100,
      indiceUv: premier('uv_index_max'),
      heuresSoleil: soleil == null ? null : soleil / 3600,
    );
  }

  static PrevisionJour _jour(Map<String, dynamic> d, int i) {
    final code = _nombre(d['weather_code'][i]).toInt();
    final mm = _nombre(d['precipitation_sum'][i]);
    final probabilite = _nombre(d['precipitation_probability_max'][i]).round();
    final temps = Temps.journee(
      code: code,
      pluieMm: mm,
      probabilite: probabilite,
      nuages: _nombre(d['cloud_cover_mean'][i]),
    );
    return PrevisionJour(
      date: DateTime.parse(d['time'][i] as String),
      tempMin: _nombre(d['temperature_2m_min'][i]),
      tempMax: _nombre(d['temperature_2m_max'][i]),
      weatherCode: code,
      condition: temps.libelle,
      icone: temps.name,
      probabilitePluie: probabilite,
      pluieMm: mm,
    );
  }
}

/// Conseil du moment, déduit uniquement des valeurs affichées à l'écran.
String conseilAgricole(MeteoLocale m, PrevisionJour? aujourdhui) {
  if (m.temps == Temps.orage) return 'Orage en cours : quittez les champs et ne restez pas sous un arbre isolé.';
  if (m.temps.mouille) return 'Il pleut : reportez les traitements et mettez vos récoltes à l\'abri.';
  if (aujourdhui != null && aujourdhui.pluieMm >= 5 && aujourdhui.probabilitePluie >= 50) {
    return 'Pluie probable aujourd\'hui : évitez les traitements et protégez le séchage.';
  }
  if (m.vent >= 20) return 'Vent soutenu : évitez de pulvériser, le produit serait emporté.';
  if (m.temps == Temps.rosee) return 'Feuilles mouillées par la rosée : attendez qu\'elles sèchent avant de traiter.';
  if (m.temperature >= 34) return 'Forte chaleur : arrosez tôt le matin ou en fin de journée.';
  return 'Conditions favorables aux travaux des champs et au séchage des récoltes.';
}
