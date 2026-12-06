import 'package:flutter/material.dart';

/// Les 4 grandes filières agricoles du jeu
enum FiliereType {
  maraichage,
  vivrier,
  medicinales,
  perennes,
}

extension FiliereTypeExt on FiliereType {
  String get id {
    switch (this) {
      case FiliereType.maraichage:
        return 'maraichage';
      case FiliereType.vivrier:
        return 'vivrier';
      case FiliereType.medicinales:
        return 'medicinales';
      case FiliereType.perennes:
        return 'perennes';
    }
  }

  String get titre {
    switch (this) {
      case FiliereType.maraichage:
        return 'Maraîchage de contre-saison';
      case FiliereType.vivrier:
        return 'Cultures vivrières';
      case FiliereType.medicinales:
        return 'Plantes médicinales & aromatiques';
      case FiliereType.perennes:
        return 'Cultures pérennes de rente';
    }
  }

  String get sousTitre {
    switch (this) {
      case FiliereType.maraichage:
        return 'Tomate, Piment, Oignon, Concombre, Gombo';
      case FiliereType.vivrier:
        return 'Maïs hybride, Riz irrigué, Manioc, Plantain';
      case FiliereType.medicinales:
        return 'Gingembre, Curcuma, Moringa, Artemisia';
      case FiliereType.perennes:
        return 'Palmier à huile, Anacardier, Cocotier, Papaye';
    }
  }

  String get dureeCycle {
    switch (this) {
      case FiliereType.maraichage:
        return '60 - 90 jours';
      case FiliereType.vivrier:
        return '90 - 150 jours';
      case FiliereType.medicinales:
        return '120 - 240 jours';
      case FiliereType.perennes:
        return '3 - 5 ans';
    }
  }

  String get difficulte {
    switch (this) {
      case FiliereType.maraichage:
        return 'Accessible';
      case FiliereType.vivrier:
        return 'Intermédiaire';
      case FiliereType.medicinales:
        return 'Avancé';
      case FiliereType.perennes:
        return 'Expert';
    }
  }

  int get etoilesDifficulte {
    switch (this) {
      case FiliereType.maraichage:
        return 2;
      case FiliereType.vivrier:
        return 3;
      case FiliereType.medicinales:
        return 4;
      case FiliereType.perennes:
        return 5;
    }
  }

  Color get couleurTheme {
    switch (this) {
      case FiliereType.maraichage:
        return const Color(0xFF2E7D32);
      case FiliereType.vivrier:
        return const Color(0xFFF57F17);
      case FiliereType.medicinales:
        return const Color(0xFF00897B);
      case FiliereType.perennes:
        return const Color(0xFF6D4C41);
    }
  }

  IconData get icone {
    switch (this) {
      case FiliereType.maraichage:
        return Icons.eco_rounded;
      case FiliereType.vivrier:
        return Icons.grass_rounded;
      case FiliereType.medicinales:
        return Icons.spa_rounded;
      case FiliereType.perennes:
        return Icons.park_rounded;
    }
  }

  String get jsonFileName {
    switch (this) {
      case FiliereType.maraichage:
        return 'agri_master_maraichage.json';
      case FiliereType.vivrier:
        return 'agri_master_vivrier.json';
      case FiliereType.medicinales:
        return 'agri_master_medicinales.json';
      case FiliereType.perennes:
        return 'agri_master_perennes.json';
    }
  }

  String get imagePath {
    switch (this) {
      case FiliereType.maraichage:
        return 'assets/images/designquizz/filieres/filiere_maraichage.webp';
      case FiliereType.vivrier:
        return 'assets/images/designquizz/filieres/filiere_vivrier.webp';
      case FiliereType.medicinales:
        return 'assets/images/designquizz/filieres/filiere_medicinales.webp';
      case FiliereType.perennes:
        return 'assets/images/designquizz/filieres/filiere_perennes.webp';
    }
  }
}

/// Spéculation agricole (ex. Tomate, Piment, Maïs)
class CultureSpeculation {
  final String id;
  final String nom;
  final FiliereType filiere;
  final String cycle;
  final int capitalDepartFCFA;
  final String rendementCible;
  final double rendementMaxTha;
  final int prixVenteMoyenKgFCFA;
  final String imageHero;
  final String description;

  const CultureSpeculation({
    required this.id,
    required this.nom,
    required this.filiere,
    required this.cycle,
    required this.capitalDepartFCFA,
    required this.rendementCible,
    required this.rendementMaxTha,
    required this.prixVenteMoyenKgFCFA,
    required this.imageHero,
    required this.description,
  });

  /// Liste de toutes les cultures prévues
  static const List<CultureSpeculation> toutes = [
    // MARAÎCHAGE
    CultureSpeculation(
      id: 'tomate',
      nom: 'Tomate',
      filiere: FiliereType.maraichage,
      cycle: '75-90 jours',
      capitalDepartFCFA: 500000,
      rendementCible: '30 t/ha',
      rendementMaxTha: 35.0,
      prixVenteMoyenKgFCFA: 350,
      imageHero: 'assets/images/designquizz/heros/tomate_hero.webp',
      description: 'Reine du maraîchage de contre-saison, très rentable sous irrigation maîtrisée.',
    ),
    CultureSpeculation(
      id: 'piment',
      nom: 'Piment',
      filiere: FiliereType.maraichage,
      cycle: '90-120 jours',
      capitalDepartFCFA: 400000,
      rendementCible: '15 t/ha',
      rendementMaxTha: 18.0,
      prixVenteMoyenKgFCFA: 600,
      imageHero: 'assets/images/designquizz/heros/piment.webp',
      description: 'Forte valeur ajoutée locale et export, résistant aux stress thermiques.',
    ),
    CultureSpeculation(
      id: 'oignon',
      nom: 'Oignon',
      filiere: FiliereType.maraichage,
      cycle: '90-110 jours',
      capitalDepartFCFA: 450000,
      rendementCible: '25 t/ha',
      rendementMaxTha: 30.0,
      prixVenteMoyenKgFCFA: 400,
      imageHero: 'assets/images/designquizz/heros/oignon.webp',
      description: 'Excellente aptitude à la conservation et forte demande sur les marchés urbains.',
    ),
    CultureSpeculation(
      id: 'concombre',
      nom: 'Concombre',
      filiere: FiliereType.maraichage,
      cycle: '50-60 jours',
      capitalDepartFCFA: 350000,
      rendementCible: '28 t/ha',
      rendementMaxTha: 32.0,
      prixVenteMoyenKgFCFA: 300,
      imageHero: 'assets/images/designquizz/heros/concombre.webp',
      description: 'Cycle ultra-court et rotation rapide pour un retour sur investissement express.',
    ),
    CultureSpeculation(
      id: 'gombo',
      nom: 'Gombo',
      filiere: FiliereType.maraichage,
      cycle: '60-75 jours',
      capitalDepartFCFA: 300000,
      rendementCible: '12 t/ha',
      rendementMaxTha: 15.0,
      prixVenteMoyenKgFCFA: 350,
      imageHero: 'assets/images/designquizz/heros/gombo.webp',
      description: 'Culture robuste, rustique et très appréciée dans les sauces traditionnelles.',
    ),

    // VIVRIER
    CultureSpeculation(
      id: 'mais_hybride',
      nom: 'Maïs',
      filiere: FiliereType.vivrier,
      cycle: '90-105 jours',
      capitalDepartFCFA: 350000,
      rendementCible: '6 t/ha',
      rendementMaxTha: 8.0,
      prixVenteMoyenKgFCFA: 220,
      imageHero: 'assets/images/designquizz/heros/crop_mais.webp',
      description: 'Base de la sécurité alimentaire, fort potentiel avec fertilisation équilibrée.',
    ),
    CultureSpeculation(
      id: 'riz_irrigue',
      nom: 'Riz',
      filiere: FiliereType.vivrier,
      cycle: '110-130 jours',
      capitalDepartFCFA: 350000,
      rendementCible: '7 t/ha',
      rendementMaxTha: 9.0,
      prixVenteMoyenKgFCFA: 380,
      imageHero: 'assets/images/designquizz/heros/crop_riz.webp',
      description: 'Culture stratégique des bas-fonds aménagés et des périmètres irrigués.',
    ),
    CultureSpeculation(
      id: 'soja',
      nom: 'Soja',
      filiere: FiliereType.vivrier,
      cycle: '90-110 jours',
      capitalDepartFCFA: 600000,
      rendementCible: '3 t/ha',
      rendementMaxTha: 4.5,
      prixVenteMoyenKgFCFA: 450,
      imageHero: 'assets/images/designquizz/heros/crop_soja.webp',
      description: 'Légumineuse riche en protéines, très demandée pour l\'alimentation et l\'export.',
    ),
    CultureSpeculation(
      id: 'manioc',
      nom: 'Manioc',
      filiere: FiliereType.vivrier,
      cycle: '10-12 mois',
      capitalDepartFCFA: 300000,
      rendementCible: '25 t/ha',
      rendementMaxTha: 35.0,
      prixVenteMoyenKgFCFA: 120,
      imageHero: 'assets/images/designquizz/heros/manioc.webp',
      description: 'Bouclier anti-sécheresse par excellence, transformable en gari et cossettes.',
    ),
    CultureSpeculation(
      id: 'banane_plantain',
      nom: 'Banane plantain',
      filiere: FiliereType.vivrier,
      cycle: '12-14 mois',
      capitalDepartFCFA: 600000,
      rendementCible: '20 t/ha',
      rendementMaxTha: 28.0,
      prixVenteMoyenKgFCFA: 450,
      imageHero: 'assets/images/designquizz/heros/banane_plantain.webp',
      description: 'Forte valeur marchande en zones humides, exige paillage et apport organique.',
    ),

    // MÉDICINALES & AROMATIQUES
    CultureSpeculation(
      id: 'gingembre',
      nom: 'Gingembre',
      filiere: FiliereType.medicinales,
      cycle: '8-9 mois',
      capitalDepartFCFA: 700000,
      rendementCible: '18 t/ha',
      rendementMaxTha: 24.0,
      prixVenteMoyenKgFCFA: 750,
      imageHero: 'assets/images/designquizz/heros/gingembre.webp',
      description: 'Rhizome à haute valeur marchande, forte demande en boissons et cosmétiques.',
    ),
    CultureSpeculation(
      id: 'curcuma',
      nom: 'Curcuma',
      filiere: FiliereType.medicinales,
      cycle: '8-9 mois',
      capitalDepartFCFA: 650000,
      rendementCible: '16 t/ha',
      rendementMaxTha: 22.0,
      prixVenteMoyenKgFCFA: 800,
      imageHero: 'assets/images/designquizz/heros/curcuma.webp',
      description: 'L\'or jaune de la santé, remarquable conservation et vertus antioxydantes.',
    ),

    // PÉRENNES & RENTE
    CultureSpeculation(
      id: 'coton',
      nom: 'Coton',
      filiere: FiliereType.perennes,
      cycle: '150-180 jours',
      capitalDepartFCFA: 450000,
      rendementCible: '2.5 t/ha',
      rendementMaxTha: 3.5,
      prixVenteMoyenKgFCFA: 300,
      imageHero: 'assets/images/designquizz/heros/crop_coton.webp',
      description: 'L\'or blanc ouest-africain, filière industrielle structurée et sécurisante.',
    ),
    CultureSpeculation(
      id: 'palmier_huile',
      nom: 'Palmier à huile (Tenera)',
      filiere: FiliereType.perennes,
      cycle: '3 ans avant 1ère récolte',
      capitalDepartFCFA: 1200000,
      rendementCible: '15 t/ha/an',
      rendementMaxTha: 20.0,
      prixVenteMoyenKgFCFA: 150,
      imageHero: 'assets/images/designquizz/heros/tomate_hero.webp',
      description: 'Investissement patrimonial rentable sur plus de 25 ans.',
    ),
  ];

  String get difficulteLabel {
    if (capitalDepartFCFA <= 350000) return 'Facile';
    if (capitalDepartFCFA <= 550000) return 'Moyen';
    return 'Difficile';
  }

  int get pointsReward {
    if (capitalDepartFCFA <= 350000) return 100;
    if (capitalDepartFCFA <= 550000) return 150;
    return 200;
  }

  static List<CultureSpeculation> parFiliere(FiliereType filiere) {
    return toutes.where((c) => c.filiere == filiere).toList();
  }

  static CultureSpeculation parId(String id) {
    return toutes.firstWhere(
      (c) => c.id == id,
      orElse: () => toutes.first,
    );
  }
}

/// Nœud d'étape dans la Roadmap des 8 étapes
enum EtapeStatut {
  termine,
  actif,
  verrouille,
}

class EtapeRoadmap {
  final int numero;
  final String titre;
  final String description;
  final String imageEtape;
  final EtapeStatut statut;
  final int etoiles;
  final int meilleurScore;
  final bool aMissionCrise;

  const EtapeRoadmap({
    required this.numero,
    required this.titre,
    required this.description,
    required this.imageEtape,
    required this.statut,
    required this.etoiles,
    required this.meilleurScore,
    this.aMissionCrise = false,
  });

  static const List<String> titresOfficiels = [
    'Choix et analyse du terrain',
    'Préparation du sol et irrigation',
    'Choix des semences et pépinière',
    'Mise en terre / Repiquage',
    'Entretien et fertilisation',
    'Pollinisation et fructification',
    'Récolte et conservation',
    'Commercialisation et vente',
  ];
}

/// Option de réponse dans un QCM
class OptionQuiz {
  final String id;
  final String texte;
  final bool correct;

  const OptionQuiz({
    required this.id,
    required this.texte,
    required this.correct,
  });

  factory OptionQuiz.fromJson(Map<String, dynamic> json) {
    return OptionQuiz(
      id: json['id'] as String? ?? 'A',
      texte: json['texte'] as String? ?? '',
      correct: json['correct'] as bool? ?? false,
    );
  }
}

/// Question complète issue des fichiers JSON
class QuestionQuiz {
  final String id;
  final String filiere;
  final String culture;
  final int etape;
  final String titreEtape;
  final String typeEvenement;
  final String formatQuestion;
  final String contexte;
  final String question;
  final List<OptionQuiz> options;
  final String explicationReelle;
  final String? imagePrincipale;
  final String? imageDiagnostic;
  final int xpGain;
  final int santeCultureImpact;
  final double rendementImpact;

  const QuestionQuiz({
    required this.id,
    required this.filiere,
    required this.culture,
    required this.etape,
    required this.titreEtape,
    required this.typeEvenement,
    required this.formatQuestion,
    required this.contexte,
    required this.question,
    required this.options,
    required this.explicationReelle,
    this.imagePrincipale,
    this.imageDiagnostic,
    this.xpGain = 15,
    this.santeCultureImpact = -5,
    this.rendementImpact = 0.5,
  });

  factory QuestionQuiz.fromJson(Map<String, dynamic> json) {
    final optsJson = (json['options'] as List<dynamic>?) ?? [];
    final options = optsJson.map((o) => OptionQuiz.fromJson(o as Map<String, dynamic>)).toList();

    final impactSucces = (json['impact_jeu']?['succes'] as Map<String, dynamic>?) ?? {};
    final impactEchec = (json['impact_jeu']?['echec'] as Map<String, dynamic>?) ?? {};

    int xp = 15;
    if (impactSucces['xp'] != null) {
      xp = (impactSucces['xp'] as num).toInt();
    }

    int santeMalus = -5;
    if (impactEchec['sante_culture'] != null) {
      final s = impactEchec['sante_culture'].toString().replaceAll('%', '').replaceAll('-', '').trim();
      santeMalus = -(int.tryParse(s) ?? 5);
    }

    double rend = 0.5;
    if (impactSucces['rendement_bonus'] != null) {
      final r = impactSucces['rendement_bonus'].toString().replaceAll('%', '').replaceAll('+', '').trim();
      rend = (double.tryParse(r) ?? 1.0) * 0.2;
    }

    final media = json['media'] as Map<String, dynamic>?;

    return QuestionQuiz(
      id: json['id'] as String? ?? '',
      filiere: json['filiere'] as String? ?? '',
      culture: json['culture'] as String? ?? '',
      etape: json['etape'] as int? ?? 1,
      titreEtape: json['titre_etape'] as String? ?? '',
      typeEvenement: json['type_evenement'] as String? ?? 'Question_Technique',
      formatQuestion: json['format_question'] as String? ?? 'QCM_4',
      contexte: json['contexte'] as String? ?? '',
      question: json['question'] as String? ?? '',
      options: options,
      explicationReelle: json['explication_reelle'] as String? ?? '',
      imagePrincipale: media?['image_principale'] as String?,
      imageDiagnostic: media?['image_diagnostic'] as String?,
      xpGain: xp,
      santeCultureImpact: santeMalus,
      rendementImpact: rend,
    );
  }

  /// Résout le chemin WebP dédié pour cette question si disponible
  String getImagePathResolution() {
    // Si c'est une question de tomate avec une image individuelle convertie
    if (culture.toLowerCase().contains('tomate') && id.startsWith('MAR_TOM_')) {
      final specifique = 'assets/images/designquizz/etapes/maraichage/tomate/$id.webp';
      return specifique;
    }
    // Sinon image de l'étape
    if (imagePrincipale != null && imagePrincipale!.isNotEmpty) {
      return imagePrincipale!;
    }
    return 'assets/images/designquizz/etapes/maraichage/tomate_etape_$etape.webp';
  }
}

/// État persistant du projet de culture en cours pour le joueur
class ProjetAgricoleState {
  final String cultureId;
  final int etapeActuelle;
  final int tresorerieFCFA;
  final int santeCulture; // 0 à 100 %
  final double rendementEstimeTha;
  final Map<int, int> scoresParEtape; // etape (1..8) -> score (0..10)
  final Map<int, int> etoilesParEtape; // etape (1..8) -> etoiles (0..3)
  final int chargesTotalesFCFA;
  final int crisesResolues;
  final bool estTermine;

  const ProjetAgricoleState({
    required this.cultureId,
    required this.etapeActuelle,
    required this.tresorerieFCFA,
    required this.santeCulture,
    required this.rendementEstimeTha,
    required this.scoresParEtape,
    required this.etoilesParEtape,
    required this.chargesTotalesFCFA,
    required this.crisesResolues,
    required this.estTermine,
  });

  factory ProjetAgricoleState.nouveau(CultureSpeculation c) {
    return ProjetAgricoleState(
      cultureId: c.id,
      etapeActuelle: 1,
      tresorerieFCFA: c.capitalDepartFCFA,
      santeCulture: 100,
      rendementEstimeTha: c.rendementMaxTha * 0.75,
      scoresParEtape: {},
      etoilesParEtape: {},
      chargesTotalesFCFA: 0,
      crisesResolues: 0,
      estTermine: false,
    );
  }

  ProjetAgricoleState copyWith({
    int? etapeActuelle,
    int? tresorerieFCFA,
    int? santeCulture,
    double? rendementEstimeTha,
    Map<int, int>? scoresParEtape,
    Map<int, int>? etoilesParEtape,
    int? chargesTotalesFCFA,
    int? crisesResolues,
    bool? estTermine,
  }) {
    return ProjetAgricoleState(
      cultureId: cultureId,
      etapeActuelle: etapeActuelle ?? this.etapeActuelle,
      tresorerieFCFA: tresorerieFCFA ?? this.tresorerieFCFA,
      santeCulture: santeCulture ?? this.santeCulture,
      rendementEstimeTha: rendementEstimeTha ?? this.rendementEstimeTha,
      scoresParEtape: scoresParEtape ?? Map.from(this.scoresParEtape),
      etoilesParEtape: etoilesParEtape ?? Map.from(this.etoilesParEtape),
      chargesTotalesFCFA: chargesTotalesFCFA ?? this.chargesTotalesFCFA,
      crisesResolues: crisesResolues ?? this.crisesResolues,
      estTermine: estTermine ?? this.estTermine,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cultureId': cultureId,
      'etapeActuelle': etapeActuelle,
      'tresorerieFCFA': tresorerieFCFA,
      'santeCulture': santeCulture,
      'rendementEstimeTha': rendementEstimeTha,
      'scoresParEtape': scoresParEtape.map((k, v) => MapEntry(k.toString(), v)),
      'etoilesParEtape': etoilesParEtape.map((k, v) => MapEntry(k.toString(), v)),
      'chargesTotalesFCFA': chargesTotalesFCFA,
      'crisesResolues': crisesResolues,
      'estTermine': estTermine,
    };
  }

  factory ProjetAgricoleState.fromJson(Map<String, dynamic> json) {
    final scoresRaw = (json['scoresParEtape'] as Map<String, dynamic>?) ?? {};
    final etoilesRaw = (json['etoilesParEtape'] as Map<String, dynamic>?) ?? {};

    return ProjetAgricoleState(
      cultureId: json['cultureId'] as String? ?? 'tomate',
      etapeActuelle: json['etapeActuelle'] as int? ?? 1,
      tresorerieFCFA: json['tresorerieFCFA'] as int? ?? 500000,
      santeCulture: json['santeCulture'] as int? ?? 100,
      rendementEstimeTha: (json['rendementEstimeTha'] as num?)?.toDouble() ?? 25.0,
      scoresParEtape: scoresRaw.map((k, v) => MapEntry(int.parse(k), v as int)),
      etoilesParEtape: etoilesRaw.map((k, v) => MapEntry(int.parse(k), v as int)),
      chargesTotalesFCFA: json['chargesTotalesFCFA'] as int? ?? 0,
      crisesResolues: json['crisesResolues'] as int? ?? 0,
      estTermine: json['estTermine'] as bool? ?? false,
    );
  }
}

/// Bilan final de récolte (Mode B de l'Écran 5)
class BilanFinRecolte {
  final CultureSpeculation culture;
  final double rendementFinalKg;
  final int prixVenteKgFCFA;
  final int chiffreAffairesFCFA;
  final int chargesTotalesFCFA;
  final int margeNetteFCFA;
  final String verdict;
  final String conseil;

  const BilanFinRecolte({
    required this.culture,
    required this.rendementFinalKg,
    required this.prixVenteKgFCFA,
    required this.chiffreAffairesFCFA,
    required this.chargesTotalesFCFA,
    required this.margeNetteFCFA,
    required this.verdict,
    required this.conseil,
  });

  bool get estRentable => margeNetteFCFA > 0;
}

/// Système des 4 Grades Officiels de l'agronome
class GradeJoueur {
  final String id;
  final String titre;
  final int xpMin;
  final int xpMax;
  final IconData icone;
  final Color couleur;
  final String description;

  const GradeJoueur({
    required this.id,
    required this.titre,
    required this.xpMin,
    required this.xpMax,
    required this.icone,
    required this.couleur,
    required this.description,
  });

  static const List<GradeJoueur> grades = [
    GradeJoueur(
      id: 'ouvrier',
      titre: 'Ouvrier Agricole',
      xpMin: 0,
      xpMax: 500,
      icone: Icons.pan_tool_rounded,
      couleur: Color(0xFF8D6E63),
      description: 'Apprentissage des gestes essentiels du travail de la terre.',
    ),
    GradeJoueur(
      id: 'exploitant',
      titre: 'Exploitant Agricole',
      xpMin: 500,
      xpMax: 1500,
      icone: Icons.agriculture_rounded,
      couleur: Color(0xFF43A047),
      description: 'Gestion autonome des parcelles et respect des calendriers culturaux.',
    ),
    GradeJoueur(
      id: 'chef',
      titre: 'Chef d\'Exploitation',
      xpMin: 1500,
      xpMax: 3000,
      icone: Icons.workspace_premium_rounded,
      couleur: Color(0xFFFB8C00),
      description: 'Pilotage technico-économique, optimisation des charges et rendements.',
    ),
    GradeJoueur(
      id: 'ingenieur',
      titre: 'Ingénieur Agronome',
      xpMin: 3000,
      xpMax: 999999,
      icone: Icons.military_tech_rounded,
      couleur: Color(0xFFD81B60),
      description: 'Maître suprême des filières, expert en rentabilité et gestion des crises.',
    ),
  ];

  static GradeJoueur gradeActuel(int xp) {
    for (int i = grades.length - 1; i >= 0; i--) {
      if (xp >= grades[i].xpMin) return grades[i];
    }
    return grades.first;
  }
}

/// Joueur dans le classement compétition
class JoueurClassement {
  final int rang;
  final String nom;
  final String region;
  final int xp;
  final int margeNetteFCFA;
  final String grade;
  final bool estMoi;

  const JoueurClassement({
    required this.rang,
    required this.nom,
    required this.region,
    required this.xp,
    required this.margeNetteFCFA,
    required this.grade,
    this.estMoi = false,
  });
}
