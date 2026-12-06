import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quiz_game_models.dart';

class QuizGameService {
  static final QuizGameService _instance = QuizGameService._internal();
  factory QuizGameService() => _instance;
  QuizGameService._internal();

  final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);

  // Clés SharedPreferences
  static const String _kKeyXP = 'quiz_game_xp';
  static const String _kKeyPieces = 'quiz_agri_grains';
  static const String _kKeyGemmes = 'quiz_agri_gemmes';
  static const String _kKeyStreak = 'quiz_agri_streak_jours';
  static const String _kKeyDernierJeu = 'quiz_game_dernier_jour';
  static const String _kPrefixProjet = 'quiz_game_projet_';

  // Cache mémoire des questions JSON
  final Map<String, List<QuestionQuiz>> _questionsCache = {};

  // ──────────────────────────────────────────────────────────
  // 1. GESTION DU PROFIL JOUEUR (XP, Grade, Pièces, Gemmes)
  // ──────────────────────────────────────────────────────────

  Future<int> getXPTotal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kKeyXP) ?? 350; // Démarre avec un petit bonus d'accueil
  }

  Future<GradeJoueur> getGradeActuel() async {
    final xp = await getXPTotal();
    return GradeJoueur.gradeActuel(xp);
  }

  Future<int> ajouterXP(int xpGagne) async {
    final prefs = await SharedPreferences.getInstance();
    final actuel = prefs.getInt(_kKeyXP) ?? 350;
    final nouveau = actuel + xpGagne;
    await prefs.setInt(_kKeyXP, nouveau);
    changeNotifier.value++;
    return nouveau;
  }

  Future<int> getTotalGrains() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kKeyPieces) ?? 1500;
  }

  Future<int> getTotalGemmes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kKeyGemmes) ?? 25;
  }

  Future<void> modifierGrains(int delta) async {
    final prefs = await SharedPreferences.getInstance();
    final actuel = prefs.getInt(_kKeyPieces) ?? 1500;
    await prefs.setInt(_kKeyPieces, (actuel + delta).clamp(0, 9999999));
    changeNotifier.value++;
  }

  Future<void> modifierGemmes(int delta) async {
    final prefs = await SharedPreferences.getInstance();
    final actuel = prefs.getInt(_kKeyGemmes) ?? 25;
    await prefs.setInt(_kKeyGemmes, (actuel + delta).clamp(0, 99999));
    changeNotifier.value++;
  }

  Future<int> getStreakJours() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kKeyStreak) ?? 1;
  }

  Future<void> actualiserStreak() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final dernier = prefs.getString(_kKeyDernierJeu);
    if (dernier == null) {
      await prefs.setString(_kKeyDernierJeu, today);
      await prefs.setInt(_kKeyStreak, 1);
    } else if (dernier != today) {
      final dernierDate = DateTime.parse(dernier);
      final difference = DateTime.now().difference(dernierDate).inDays;
      if (difference == 1) {
        final s = (prefs.getInt(_kKeyStreak) ?? 1) + 1;
        await prefs.setInt(_kKeyStreak, s);
      } else if (difference > 1) {
        await prefs.setInt(_kKeyStreak, 1);
      }
      await prefs.setString(_kKeyDernierJeu, today);
    }
    changeNotifier.value++;
  }

  // ──────────────────────────────────────────────────────────
  // 2. GESTION DES PROJETS DE CULTURE (Roadmap & Sauvegarde)
  // ──────────────────────────────────────────────────────────

  Future<ProjetAgricoleState> getProjet(CultureSpeculation culture) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_kPrefixProjet${culture.id}');
    if (raw != null) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        return ProjetAgricoleState.fromJson(map);
      } catch (_) {}
    }
    // Si aucun projet, créer un projet neuf
    final nouveau = ProjetAgricoleState.nouveau(culture);
    await sauvegarderProjet(nouveau);
    return nouveau;
  }

  Future<void> sauvegarderProjet(ProjetAgricoleState projet) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(projet.toJson());
    await prefs.setString('$_kPrefixProjet${projet.cultureId}', raw);
    changeNotifier.value++;
  }

  Future<ProjetAgricoleState> demarrerNouveauProjet(CultureSpeculation culture) async {
    final nouveau = ProjetAgricoleState.nouveau(culture);
    await sauvegarderProjet(nouveau);
    return nouveau;
  }

  Future<int> getCulturesCompleteesCount(FiliereType filiere) async {
    final prefs = await SharedPreferences.getInstance();
    final cultures = CultureSpeculation.parFiliere(filiere);
    int count = 0;
    for (final c in cultures) {
      final raw = prefs.getString('$_kPrefixProjet${c.id}');
      if (raw != null) {
        try {
          final p = ProjetAgricoleState.fromJson(jsonDecode(raw));
          if (p.estTermine || p.etapeActuelle > 8) count++;
        } catch (_) {}
      }
    }
    return count;
  }

  Future<List<ProjetAgricoleState>> getTousLesProjets() async {
    final prefs = await SharedPreferences.getInstance();
    final list = <ProjetAgricoleState>[];
    for (final c in CultureSpeculation.toutes) {
      final raw = prefs.getString('$_kPrefixProjet${c.id}');
      if (raw != null) {
        try {
          list.add(ProjetAgricoleState.fromJson(jsonDecode(raw)));
        } catch (_) {}
      }
    }
    return list;
  }

  // ──────────────────────────────────────────────────────────
  // 3. CHARGEMENT DES QUESTIONS DEPUIS LES JSON OFFICIELS
  // ──────────────────────────────────────────────────────────

  Future<List<QuestionQuiz>> chargerQuestionsEtape({
    required FiliereType filiere,
    required String cultureNom,
    required int etape,
  }) async {
    final key = filiere.id;
    if (!_questionsCache.containsKey(key)) {
      try {
        final path = 'assets/data/quiz/${filiere.jsonFileName}';
        final content = await rootBundle.loadString(path);
        final map = jsonDecode(content) as Map<String, dynamic>;
        final questionsJson = (map['questions'] as List<dynamic>?) ?? [];
        _questionsCache[key] = questionsJson
            .map((q) => QuestionQuiz.fromJson(q as Map<String, dynamic>))
            .toList();
      } catch (e) {
        debugPrint('Erreur chargement JSON quiz $key : $e');
        _questionsCache[key] = [];
      }
    }

    final toutesQuestions = _questionsCache[key] ?? [];

    // Filtrer par culture et par étape
    final filtre = toutesQuestions.where((q) {
      final memeCulture = q.culture.toLowerCase().trim() == cultureNom.toLowerCase().trim();
      final memeEtape = q.etape == etape;
      return memeCulture && memeEtape;
    }).toList();

    if (filtre.isNotEmpty) {
      return filtre.take(10).toList();
    }

    // Si pas de correspondance exacte pour cette culture, prendre les questions de l'étape de la filière
    final fallbackEtape = toutesQuestions.where((q) => q.etape == etape).toList();
    if (fallbackEtape.isNotEmpty) {
      return fallbackEtape.take(10).toList();
    }

    return toutesQuestions.take(10).toList();
  }

  // ──────────────────────────────────────────────────────────
  // 4. CLASSEMENT COMPÉTITION (Togo & Régions)
  // ──────────────────────────────────────────────────────────

  Future<List<JoueurClassement>> getClassement({
    required String filtreRegion,
    required bool triParMarge,
  }) async {
    final monXP = await getXPTotal();
    final monProjet = await getProjet(CultureSpeculation.parId('tomate'));
    final maMarge = (monProjet.tresorerieFCFA - 500000).clamp(-150000, 1200000);

    final List<JoueurClassement> mockJoueurs = [
      JoueurClassement(
        rang: 1,
        nom: 'Koffi Mensah',
        region: 'Plateaux',
        xp: 4850,
        margeNetteFCFA: 1450000,
        grade: 'Ingénieur Agronome',
      ),
      JoueurClassement(
        rang: 2,
        nom: 'Abla Mawulawoè',
        region: 'Maritime',
        xp: 4200,
        margeNetteFCFA: 1320000,
        grade: 'Ingénieur Agronome',
      ),
      JoueurClassement(
        rang: 3,
        nom: 'Komlan Agbémégan',
        region: 'Centrale',
        xp: 3850,
        margeNetteFCFA: 1180000,
        grade: 'Chef d\'Exploitation',
      ),
      JoueurClassement(
        rang: 4,
        nom: 'Germain (Vous)',
        region: 'Maritime',
        xp: monXP,
        margeNetteFCFA: maMarge,
        grade: (await getGradeActuel()).titre,
        estMoi: true,
      ),
      JoueurClassement(
        rang: 5,
        nom: 'Yao Badjassim',
        region: 'Kara',
        xp: 2950,
        margeNetteFCFA: 920000,
        grade: 'Chef d\'Exploitation',
      ),
      JoueurClassement(
        rang: 6,
        nom: 'Akossiwa Dovi',
        region: 'Savanes',
        xp: 2400,
        margeNetteFCFA: 810000,
        grade: 'Exploitant Agricole',
      ),
      JoueurClassement(
        rang: 7,
        nom: 'Séna Tétégan',
        region: 'Maritime',
        xp: 1950,
        margeNetteFCFA: 740000,
        grade: 'Exploitant Agricole',
      ),
      JoueurClassement(
        rang: 8,
        nom: 'Fousséni Traoré',
        region: 'Centrale',
        xp: 1620,
        margeNetteFCFA: 650000,
        grade: 'Exploitant Agricole',
      ),
    ];

    List<JoueurClassement> filtres = mockJoueurs;
    if (filtreRegion != 'National (Togo)' && filtreRegion != 'Entre Amis') {
      filtres = mockJoueurs.where((j) => j.region == filtreRegion || j.estMoi).toList();
    }

    if (triParMarge) {
      filtres.sort((a, b) => b.margeNetteFCFA.compareTo(a.margeNetteFCFA));
    } else {
      filtres.sort((a, b) => b.xp.compareTo(a.xp));
    }

    // Réassigner les rangs
    return List.generate(filtres.length, (i) {
      final j = filtres[i];
      return JoueurClassement(
        rang: i + 1,
        nom: j.nom,
        region: j.region,
        xp: j.xp,
        margeNetteFCFA: j.margeNetteFCFA,
        grade: j.grade,
        estMoi: j.estMoi,
      );
    });
  }

  // ──────────────────────────────────────────────────────────
  // 5. STATISTIQUES AGRONOME & RADAR (4 FILIÈRES)
  // ──────────────────────────────────────────────────────────

  Future<Map<String, double>> getRadarFilieres() async {
    final projets = await getTousLesProjets();
    double maraichage = 0.75;
    double vivrier = 0.40;
    double medicinales = 0.25;
    double perennes = 0.15;

    for (final p in projets) {
      final c = CultureSpeculation.parId(p.cultureId);
      final ratio = (p.etapeActuelle / 8.0).clamp(0.0, 1.0);
      switch (c.filiere) {
        case FiliereType.maraichage:
          maraichage = (maraichage + ratio) / 2;
          break;
        case FiliereType.vivrier:
          vivrier = (vivrier + ratio) / 2;
          break;
        case FiliereType.medicinales:
          medicinales = (medicinales + ratio) / 2;
          break;
        case FiliereType.perennes:
          perennes = (perennes + ratio) / 2;
          break;
      }
    }

    return {
      'Maraîchage': maraichage.clamp(0.1, 1.0),
      'Vivrier': vivrier.clamp(0.1, 1.0),
      'Médicinales': medicinales.clamp(0.1, 1.0),
      'Pérennes': perennes.clamp(0.1, 1.0),
    };
  }
}
