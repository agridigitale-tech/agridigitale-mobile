import 'dart:convert';

/// Modèle représentant un bulletin agro-météorologique complet
class RegionMeteo {
  final String code; // 'savanes', 'kara', 'centrale', 'plateaux', 'maritime'
  final String nom;
  final String chefLieu;
  final String condition;
  final String icone; // 'soleil', 'nuage', 'orage', 'pluie', 'eclaircie'
  final double tempMin;
  final double tempMax;
  final bool pluie;
  final String conseil;

  const RegionMeteo({
    required this.code,
    required this.nom,
    required this.chefLieu,
    required this.condition,
    required this.icone,
    required this.tempMin,
    required this.tempMax,
    this.pluie = false,
    this.conseil = '',
  });

  factory RegionMeteo.fromMap(Map<String, dynamic> map) {
    return RegionMeteo(
      code: map['code']?.toString().toLowerCase() ?? '',
      nom: map['nom']?.toString() ?? '',
      chefLieu: map['chefLieu']?.toString() ?? '',
      condition: map['condition']?.toString() ?? '',
      icone: map['icone']?.toString() ?? 'nuage',
      tempMin: (map['tempMin'] as num?)?.toDouble() ?? 24.0,
      tempMax: (map['tempMax'] as num?)?.toDouble() ?? 34.0,
      pluie: map['pluie'] == true,
      conseil: map['conseil']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'nom': nom,
      'chefLieu': chefLieu,
      'condition': condition,
      'icone': icone,
      'tempMin': tempMin,
      'tempMax': tempMax,
      'pluie': pluie,
      'conseil': conseil,
    };
  }
}

/// Modèle pour les prévisions météorologiques d'un jour spécifique (incluant samedi et dimanche)
class PrevisionJour {
  final DateTime date;
  final double tempMin;
  final double tempMax;
  final int weatherCode;
  final String condition;
  final String icone; // 'soleil', 'nuage', 'orage', 'pluie', 'eclaircie'
  final int probabilitePluie; // en % (ex: 20%)
  final double pluieMm; // en mm

  const PrevisionJour({
    required this.date,
    required this.tempMin,
    required this.tempMax,
    required this.weatherCode,
    required this.condition,
    required this.icone,
    this.probabilitePluie = 0,
    this.pluieMm = 0.0,
  });

  bool get estAujourdhui {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  bool get estWeekEnd {
    return date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
  }

  String get nomJourCourt {
    switch (date.weekday) {
      case DateTime.monday:
        return 'Lun';
      case DateTime.tuesday:
        return 'Mar';
      case DateTime.wednesday:
        return 'Mer';
      case DateTime.thursday:
        return 'Jeu';
      case DateTime.friday:
        return 'Ven';
      case DateTime.saturday:
        return 'Sam';
      case DateTime.sunday:
        return 'Dim';
      default:
        return '';
    }
  }

  String get nomJourComplet {
    if (estAujourdhui) return "Aujourd'hui";
    switch (date.weekday) {
      case DateTime.monday:
        return 'Lundi';
      case DateTime.tuesday:
        return 'Mardi';
      case DateTime.wednesday:
        return 'Mercredi';
      case DateTime.thursday:
        return 'Jeudi';
      case DateTime.friday:
        return 'Vendredi';
      case DateTime.saturday:
        return 'Samedi';
      case DateTime.sunday:
        return 'Dimanche';
      default:
        return '';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date.toIso8601String(),
      'tempMin': tempMin,
      'tempMax': tempMax,
      'weatherCode': weatherCode,
      'condition': condition,
      'icone': icone,
      'probabilitePluie': probabilitePluie,
      'pluieMm': pluieMm,
    };
  }

  factory PrevisionJour.fromMap(Map<String, dynamic> map) {
    return PrevisionJour(
      date: DateTime.tryParse(map['date']?.toString() ?? '') ?? DateTime.now(),
      tempMin: (map['tempMin'] as num?)?.toDouble() ?? 22.0,
      tempMax: (map['tempMax'] as num?)?.toDouble() ?? 33.0,
      weatherCode: (map['weatherCode'] as num?)?.toInt() ?? 0,
      condition: map['condition']?.toString() ?? 'Ensoleillé',
      icone: map['icone']?.toString() ?? 'soleil',
      probabilitePluie: (map['probabilitePluie'] as num?)?.toInt() ?? 0,
      pluieMm: (map['pluieMm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class BulletinMeteo {
  final String id;
  final DateTime date;
  final DateTime? dateBulletinOfficiel;
  final String titre;
  final String description;
  final String resumeMatin;
  final String resumeApresMidi;
  final String resumeNuit;
  final double tempMin;
  final double tempMax;
  final String conseilAgricole;
  final String imageUrl;
  final List<RegionMeteo> regions;
  final List<PrevisionJour> previsionsSemaine;

  const BulletinMeteo({
    required this.id,
    required this.date,
    this.dateBulletinOfficiel,
    required this.titre,
    required this.description,
    required this.resumeMatin,
    required this.resumeApresMidi,
    required this.resumeNuit,
    required this.tempMin,
    required this.tempMax,
    required this.conseilAgricole,
    required this.imageUrl,
    required this.regions,
    this.previsionsSemaine = const [],
  });

  BulletinMeteo copyWith({
    String? id,
    DateTime? date,
    DateTime? dateBulletinOfficiel,
    String? titre,
    String? description,
    String? resumeMatin,
    String? resumeApresMidi,
    String? resumeNuit,
    double? tempMin,
    double? tempMax,
    String? conseilAgricole,
    String? imageUrl,
    List<RegionMeteo>? regions,
    List<PrevisionJour>? previsionsSemaine,
  }) {
    return BulletinMeteo(
      id: id ?? this.id,
      date: date ?? this.date,
      dateBulletinOfficiel: dateBulletinOfficiel ?? this.dateBulletinOfficiel,
      titre: titre ?? this.titre,
      description: description ?? this.description,
      resumeMatin: resumeMatin ?? this.resumeMatin,
      resumeApresMidi: resumeApresMidi ?? this.resumeApresMidi,
      resumeNuit: resumeNuit ?? this.resumeNuit,
      tempMin: tempMin ?? this.tempMin,
      tempMax: tempMax ?? this.tempMax,
      conseilAgricole: conseilAgricole ?? this.conseilAgricole,
      imageUrl: imageUrl ?? this.imageUrl,
      regions: regions ?? this.regions,
      previsionsSemaine: previsionsSemaine ?? this.previsionsSemaine,
    );
  }

  /// Données de référence pour les 5 régions du Togo
  static List<RegionMeteo> get regionsParDefaut => const [
    RegionMeteo(
      code: 'savanes',
      nom: 'Savanes',
      chefLieu: 'Dapaong (Mango)',
      condition: 'Ciel dégagé, ensoleillé et très chaud',
      icone: 'soleil',
      tempMin: 24.0,
      tempMax: 37.0,
      pluie: false,
      conseil: 'Poursuite des récoltes et stockage par temps sec. Bonne ventilation nécessaire pour les greniers.',
    ),
    RegionMeteo(
      code: 'kara',
      nom: 'Kara',
      chefLieu: 'Kara (Bassar, Pagouda)',
      condition: 'Éclaircies larges avec passages nuageux',
      icone: 'eclaircie',
      tempMin: 23.0,
      tempMax: 36.0,
      pluie: false,
      conseil: 'Conditions propices aux labours légers et séchage des céréales et tubercules.',
    ),
    RegionMeteo(
      code: 'centrale',
      nom: 'Centrale',
      chefLieu: 'Sokodé (Tchamba, Sotouboua)',
      condition: 'Partiellement nuageux avec éclaircies',
      icone: 'nuage',
      tempMin: 22.0,
      tempMax: 35.0,
      pluie: false,
      conseil: 'Idéal pour le travail du sol. Surveillance de l\'humidité des semis.',
    ),
    RegionMeteo(
      code: 'plateaux',
      nom: 'Plateaux',
      chefLieu: 'Atakpamé (Kpalimé, Badou)',
      condition: 'Orages et pluies localisées l\'après-midi',
      icone: 'orage',
      tempMin: 21.0,
      tempMax: 32.0,
      pluie: true,
      conseil: 'Vigilance pour le café-cacao et séchage extérieur. Suspendre les traitements phytosanitaires l\'après-midi.',
    ),
    RegionMeteo(
      code: 'maritime',
      nom: 'Maritime',
      chefLieu: 'Lomé (Tsévié, Aného)',
      condition: 'Ciel nuageux le matin, averses orageuses locales l\'après-midi',
      icone: 'pluie',
      tempMin: 25.0,
      tempMax: 31.0,
      pluie: true,
      conseil: 'Attention aux averses orageuses en fin de journée pour les cultures maraîchères côtières.',
    ),
  ];

  factory BulletinMeteo.fromApiResponse(Map<String, dynamic> json, String urlImage) {
    final rawRegions = json['regions'];
    List<RegionMeteo> listRegions = [];
    if (rawRegions is List && rawRegions.isNotEmpty) {
      listRegions = rawRegions.map((r) => RegionMeteo.fromMap(r as Map<String, dynamic>)).toList();
    } else {
      listRegions = regionsParDefaut;
    }

    final rawDateOfficielle = json['dateBulletin'] ?? json['dateMiseAJour'];
    DateTime? dateOfficielle = rawDateOfficielle != null ? DateTime.tryParse(rawDateOfficielle.toString()) : null;

    List<PrevisionJour> listPrevisions = [];
    final rawPrevisions = json['previsions'];
    if (rawPrevisions is List && rawPrevisions.isNotEmpty) {
      listPrevisions = rawPrevisions.map((p) => PrevisionJour.fromMap(p as Map<String, dynamic>)).toList();
    }

    return BulletinMeteo(
      id: json['_id']?.toString() ?? DateTime.now().toIso8601String().substring(0, 10),
      date: json['dateMiseAJour'] != null ? DateTime.tryParse(json['dateMiseAJour'].toString()) ?? DateTime.now() : DateTime.now(),
      dateBulletinOfficiel: dateOfficielle,
      titre: json['zone'] ?? 'Bulletin agro-météorologique officiel',
      description: json['description'] ?? 'Bulletin météo officiel',
      resumeMatin: json['resumeMatin'] ??
          'Au cours de cette matinée, on observe un ciel nuageux sur l\'ensemble du pays avec des brumes matinales locales.',
      resumeApresMidi: json['resumeApresMidi'] ??
          'Dans l\'après-midi, des orages associés à quelques pluies localisées sont attendus dans la Maritime et les Plateaux.',
      resumeNuit: json['resumeNuit'] ??
          'En soirée et nuit, accalmie progressive avec un ciel variable et des températures douces.',
      tempMin: (json['tempMin'] as num?)?.toDouble() ?? 30.0,
      tempMax: (json['tempMax'] as num?)?.toDouble() ?? 37.0,
      conseilAgricole: json['conseilAgricole'] ??
          'Maritime & Plateaux : Attention aux orages pour les traitements et séchages. Régions Nord : Temps chaud favorable aux récoltes.',
      imageUrl: urlImage,
      regions: listRegions,
      previsionsSemaine: listPrevisions,
    );
  }

  factory BulletinMeteo.fromDbRow(Map<String, dynamic> row) {
    List<RegionMeteo> listRegions = [];
    final jsonStr = row['regionsJson'] as String?;
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr) as List;
        listRegions = decoded.map((e) => RegionMeteo.fromMap(e as Map<String, dynamic>)).toList();
      } catch (_) {
        listRegions = regionsParDefaut;
      }
    } else {
      listRegions = regionsParDefaut;
    }

    List<PrevisionJour> listPrevisions = [];
    final previsionsStr = row['previsionsJson'] as String?;
    if (previsionsStr != null && previsionsStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(previsionsStr) as List;
        listPrevisions = decoded.map((e) => PrevisionJour.fromMap(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }

    final rawDateOfficielle = row['dateBulletinOfficiel'] as String?;
    DateTime? dateOfficielle = rawDateOfficielle != null ? DateTime.tryParse(rawDateOfficielle) : null;

    return BulletinMeteo(
      id: row['id']?.toString() ?? '',
      date: DateTime.tryParse(row['date']?.toString() ?? '') ?? DateTime.now(),
      dateBulletinOfficiel: dateOfficielle,
      titre: row['titre']?.toString() ?? 'Bulletin agro-météorologique',
      description: '',
      resumeMatin: row['resumeMatin']?.toString() ?? '',
      resumeApresMidi: row['resumeApresMidi']?.toString() ?? '',
      resumeNuit: 'Accalmie en soirée et durant la nuit.',
      tempMin: (row['tempMin'] as num?)?.toDouble() ?? 30.0,
      tempMax: (row['tempMax'] as num?)?.toDouble() ?? 37.0,
      conseilAgricole: row['conseilAgricole']?.toString() ?? '',
      imageUrl: row['imageUrl']?.toString() ?? '',
      regions: listRegions,
      previsionsSemaine: listPrevisions,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'dateBulletinOfficiel': dateBulletinOfficiel?.toIso8601String(),
      'titre': titre,
      'resumeMatin': resumeMatin,
      'resumeApresMidi': resumeApresMidi,
      'tempMin': tempMin,
      'tempMax': tempMax,
      'conseilAgricole': conseilAgricole,
      'regionsJson': jsonEncode(regions.map((r) => r.toMap()).toList()),
      'previsionsJson': jsonEncode(previsionsSemaine.map((p) => p.toMap()).toList()),
      'imageUrl': imageUrl,
      'enregistreAt': DateTime.now().millisecondsSinceEpoch,
    };
  }
}
