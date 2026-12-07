import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../models/quiz_game_models.dart';
import '../../services/quiz_game_service.dart';
import '../../services/quiz_sound_service.dart';
import 'quiz_reward_bilan_screen.dart';

/// Écran 4 : Gameplay Quiz & Mission Crise
/// Conforme au design officiel :
/// - Arrière-plan panoramique immersif (champs verdoyants, tracteur, pousse dans le sol, soleil)
/// - Top Bar HUD : Pièces d'or 500 +, Badge Niveau 1, Bouton Pause
/// - Timer Circulaire (jauge lumineuse 30s) & Barre de progression horizontale 1/10
/// - Emplacement dédié pour l'illustration HD / photo diagnostique avec zoom interactif
/// - Carte de Question ivoire avec crête végétale supérieure & synthèse vocale TTS
/// - 4 Options capsules avec pastilles circulaires thématiques et feedback visuel
/// - Barre d'actions inférieure : Bouton Joker Indice & Bouton capsule "Valider >"
class QuizGameplayScreen extends StatefulWidget {
  final CultureSpeculation culture;
  final int etapeNumero;
  final bool estMissionCrise;

  const QuizGameplayScreen({
    super.key,
    required this.culture,
    required this.etapeNumero,
    this.estMissionCrise = false,
  });

  @override
  State<QuizGameplayScreen> createState() => _QuizGameplayScreenState();
}

class _QuizGameplayScreenState extends State<QuizGameplayScreen>
    with TickerProviderStateMixin {
  final _gameService = QuizGameService();
  final _soundService = QuizSoundService();
  final FlutterTts _tts = FlutterTts();

  List<QuestionQuiz> _questions = [];
  bool _chargement = true;
  int _questionIndex = 0;
  int _score = 0;
  int _grainsTotal = 0;
  int? _optionSelectionnee;
  bool _repondu = false;
  int _coeurs = 3;

  // Jokers
  final Set<int> _optionsElimineesParIndice = {};
  bool _indiceUtilise = false;

  // Minuteur (30 secondes par question comme sur la maquette)
  Timer? _timer;
  int _secondesRestantes = 30;
  static const int _dureeMaxChrono = 30;

  // Synthèse vocale stabilisée & contrôle auto-avance
  bool _ttsActif = true;
  bool _ttsEnLecture = false;
  int _ttsToken = 0;
  int _autoAdvanceToken = 0;

  // Animation de gain d'argent (+5 000 FCFA) lors d'une bonne réponse
  late final AnimationController _coinAnimController;
  bool _afficherGainMonnaie = false;
  final GlobalKey _cleScene = GlobalKey();
  final GlobalKey _cleBoutonValider = GlobalKey();
  final GlobalKey _cleTresorerie = GlobalKey();
  Offset? _gainDepart;
  Offset? _gainArrivee;
  bool _animPerte = false; // true : débit (rouge), false : gain (doré)

  // État local de la parcelle
  late ProjetAgricoleState _projet;

  @override
  void initState() {
    super.initState();
    _ttsActif = _soundService.voiceEnabled;
    _coinAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _coinAnimController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _afficherGainMonnaie = false);
      }
    });

    _soundService.playFiliereBgm(widget.culture.filiere);
    _initTts();
    _initialiserJeu();
  }

  Future<void> _initTts() async {
    try {
      await _tts.awaitSpeakCompletion(false);
      await _tts.setLanguage('fr-FR');
      await _tts.setSpeechRate(0.56);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _ttsEnLecture = false);
      });
      _tts.setCancelHandler(() {
        if (mounted) setState(() => _ttsEnLecture = false);
      });
      _tts.setErrorHandler((_) {
        if (mounted) setState(() => _ttsEnLecture = false);
      });
    } catch (_) {}
  }

  Future<void> _initialiserJeu() async {
    _projet = await _gameService.getProjet(widget.culture);
    final liste = await _gameService.chargerQuestionsEtape(
      filiere: widget.culture.filiere,
      cultureNom: widget.culture.nom,
      etape: widget.etapeNumero,
    );
    final grains = await _gameService.getTotalGrains();

    if (mounted) {
      setState(() {
        _grainsTotal = grains;
        _questions = liste;
        _chargement = false;
      });
      _demarrerChrono();
      if (_questions.isNotEmpty && _ttsActif) {
        final q = _questions[0];
        _lireQuestionVocale('${q.contexte}. ${q.question}');
      }
    }
  }

  void _demarrerChrono() {
    _secondesRestantes = _dureeMaxChrono;
    _lancerDecompte();
  }

  // Décompte depuis _secondesRestantes, avec un tic sonore à chaque seconde.
  void _lancerDecompte() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondesRestantes > 1) {
        setState(() => _secondesRestantes--);
        // Tic discret, puis plus fort sur les 5 dernières secondes.
        _soundService.playCountdownBeep(
          volume: _secondesRestantes <= 5 ? 0.9 : 0.35,
        );
      } else {
        timer.cancel();
        _tempsEcoule();
      }
    });
  }

  void _tempsEcoule() {
    if (_repondu) return;
    _validerChoix(autoTimeout: true);
  }

  @override
  void dispose() {
    _autoAdvanceToken++;
    _ttsToken++;
    _timer?.cancel();
    _coinAnimController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _lireQuestionVocale(String texte) async {
    if (!_ttsActif) return;
    final int token = ++_ttsToken;
    try {
      await _tts.stop();
      if (!mounted || token != _ttsToken || !_ttsActif) return;
      await _tts.setLanguage('fr-FR');
      await _tts.setSpeechRate(0.56);
      if (!mounted || token != _ttsToken || !_ttsActif) return;
      setState(() => _ttsEnLecture = true);
      await _tts.speak(texte);
    } catch (_) {
      if (mounted) setState(() => _ttsEnLecture = false);
    }
  }

  Future<void> _toggleTts() async {
    final bool nouveau = !_ttsActif;
    _ttsToken++;
    setState(() {
      _ttsActif = nouveau;
      if (!nouveau) _ttsEnLecture = false;
    });
    await _soundService.setVoiceEnabled(nouveau);
    if (!nouveau) {
      try {
        await _tts.stop();
      } catch (_) {}
    } else if (_questions.isNotEmpty && !_repondu) {
      final q = _questions[_questionIndex];
      _lireQuestionVocale('${q.contexte}. ${q.question}');
    }
  }

  void _utiliserIndice() {
    if (_indiceUtilise || _repondu || _questions.isEmpty) return;
    final q = _questions[_questionIndex];
    setState(() => _indiceUtilise = true);
    _soundService.vibrateLight();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0F381E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.lightbulb_rounded,
                color: Color(0xFFFFD54F), size: 24),
            const SizedBox(width: 8),
            Text(
              'Indice de l\'Agronome',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16),
            ),
          ],
        ),
        content: Text(
          q.explicationReelle.isNotEmpty
              ? '${q.explicationReelle.split('.').first}.'
              : 'Analysez les besoins physiologiques fondamentaux de la culture.',
          style: GoogleFonts.poppins(
              color: Colors.white70, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Compris',
              style: GoogleFonts.poppins(
                  color: const Color(0xFF00E676), fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _selectionnerOption(int index) {
    if (_repondu) return;
    setState(() {
      _optionSelectionnee = index;
    });
    _soundService.vibrateLight();
  }

  void _validerChoix({bool autoTimeout = false}) {
    if (_repondu) return;
    _timer?.cancel();
    _ttsToken++;
    _tts.stop();

    final q = _questions[_questionIndex];
    final int index = _optionSelectionnee ?? -1;
    final bool estCorrect =
        (index >= 0 && index < q.options.length && q.options[index].correct);

    setState(() {
      _repondu = true;
      _ttsEnLecture = false;
      if (estCorrect) {
        _score++;
        _gainDepart = _centreDans(_cleBoutonValider);
        _gainArrivee = _centreDans(_cleTresorerie);
        _afficherGainMonnaie = _gainDepart != null && _gainArrivee != null;
        _animPerte = false;
        _coinAnimController.forward(from: 0.0);
        // Effet sonore de gain d'argent / réussite
        _soundService.playCoin();
        _soundService.vibrateLight();
        _projet = _projet.copyWith(
          tresorerieFCFA: _projet.tresorerieFCFA + 5000,
          rendementEstimeTha: _projet.rendementEstimeTha + q.rendementImpact,
        );
      } else {
        _soundService.playWrong();
        _soundService.vibrateHeavy();
        _gainDepart = _centreDans(_cleBoutonValider);
        _gainArrivee = _centreDans(_cleTresorerie);
        _afficherGainMonnaie = _gainDepart != null && _gainArrivee != null;
        _animPerte = true;
        _coinAnimController.forward(from: 0.0);
        // Débit de 3 000 FCFA : son de pièces qui quittent le compte, après le buzzer.
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) _soundService.playMoneyLoss();
        });
        _coeurs = (_coeurs - 1).clamp(0, 3);
        _projet = _projet.copyWith(
          santeCulture:
              (_projet.santeCulture + q.santeCultureImpact).clamp(10, 100),
          tresorerieFCFA: (_projet.tresorerieFCFA - 3000).clamp(0, 9999999),
        );
      }
    });

    // Passage automatique vers la question suivante après validation
    final int token = ++_autoAdvanceToken;
    Future.delayed(Duration(milliseconds: estCorrect ? 950 : 1200), () {
      if (mounted && token == _autoAdvanceToken && _repondu) {
        _passerQuestionSuivante();
      }
    });
  }

  void _passerQuestionSuivante() {
    _autoAdvanceToken++;
    if (_questionIndex + 1 < _questions.length && _coeurs > 0) {
      setState(() {
        _questionIndex++;
        _repondu = false;
        _optionSelectionnee = null;
        _optionsElimineesParIndice.clear();
        _indiceUtilise = false;
      });
      _demarrerChrono();
      if (_ttsActif) {
        final q = _questions[_questionIndex];
        _lireQuestionVocale('${q.contexte}. ${q.question}');
      }
    } else {
      _terminerEtape();
    }
  }

  Future<void> _terminerEtape() async {
    _timer?.cancel();
    final int scoreFinal = _score;
    final int etoiles = scoreFinal >= 9
        ? 3
        : scoreFinal >= 7
            ? 2
            : scoreFinal >= 6
                ? 1
                : 0;
    final bool reussie = scoreFinal >= 6;

    final Map<int, int> nouveauxScores = Map.from(_projet.scoresParEtape);
    nouveauxScores[widget.etapeNumero] =
        math.max(nouveauxScores[widget.etapeNumero] ?? 0, scoreFinal);

    final Map<int, int> nouvellesEtoiles = Map.from(_projet.etoilesParEtape);
    nouvellesEtoiles[widget.etapeNumero] =
        math.max(nouvellesEtoiles[widget.etapeNumero] ?? 0, etoiles);

    int prochaineEtape = _projet.etapeActuelle;
    if (reussie && widget.etapeNumero == _projet.etapeActuelle) {
      prochaineEtape = widget.etapeNumero + 1;
    }

    final bool estCampagneTerminee = (widget.etapeNumero == 8 && reussie);

    final projetMaj = _projet.copyWith(
      etapeActuelle: prochaineEtape,
      scoresParEtape: nouveauxScores,
      etoilesParEtape: nouvellesEtoiles,
      estTermine: estCampagneTerminee,
    );

    await _gameService.sauvegarderProjet(projetMaj);
    await _gameService.ajouterXP(scoreFinal * 15);

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuizRewardBilanScreen(
          culture: widget.culture,
          etapeNumero: widget.etapeNumero,
          scoreObtenu: scoreFinal,
          totalQuestions: _questions.length,
          etoilesGagnees: etoiles,
          projetMaj: projetMaj,
          estFinCampagne: estCampagneTerminee,
        ),
      ),
    );
  }

  void _afficherDialoguePause() {
    _timer?.cancel();
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, _, __) => Stack(
        children: [
          // Floute tout l'écran de jeu derrière la carte.
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.28)),
            ),
          ),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 380),
                      padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.24),
                            Colors.white.withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.2),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.16),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.4)),
                              ),
                              child: const Icon(Icons.pause_rounded,
                                  color: Colors.white, size: 38),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Partie en pause',
                              style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Prenez le temps d\'analyser votre stratégie agronomique.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 13),
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.5)),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 13),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16)),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(dialogContext);
                                      Navigator.pop(
                                          context); // Quitter vers la carte
                                    },
                                    child: Text('Quitter',
                                        style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.w700)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF2E7D32),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 13),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16)),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(dialogContext);
                                      // Relance du chrono avec les secondes restantes
                                      if (!_repondu) _lancerDecompte();
                                    },
                                    child: Text('Reprendre',
                                        style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      transitionBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  void _afficherImageEnGrand(String imagePath) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: Colors.black,
                child: InteractiveViewer(
                  maxScale: 4.0,
                  child: Image.asset(
                    imagePath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(32),
                      child: Icon(Icons.broken_image_rounded,
                          color: Colors.white54, size: 64),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Pincez pour zoomer et analyser les détails agronomiques',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F1E11),
        body:
            Center(child: CircularProgressIndicator(color: Color(0xFF00E676))),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F1E11),
        appBar: AppBar(backgroundColor: const Color(0xFF1B2E1D)),
        body: Center(
          child: Text(
            'Aucune question trouvée pour cette étape.',
            style: GoogleFonts.poppins(color: Colors.white70),
          ),
        ),
      );
    }

    final q = _questions[_questionIndex];
    final String imagePath = q.getImagePathResolution();
    final size = MediaQuery.sizeOf(context);
    final double usableHeight =
        size.height - MediaQuery.paddingOf(context).vertical;
    final bool isCompact = usableHeight < 660;
    final bool isVeryCompact = usableHeight < 580;
    final bool isNarrow = size.width < 365;

    return Scaffold(
      backgroundColor: const Color(0xFF0A2212),
      body: Stack(
        key: _cleScene,
        children: [
          // ── 1. FOND PANORAMIQUE ULTRA-RÉALISTE ──
          Positioned.fill(
            child: Image.asset(
              'assets/images/designquizz/quiz_gameplay_clean_bg.webp',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Image.asset(
                'assets/images/designquizz/hub_background.webp',
                fit: BoxFit.cover,
              ),
            ),
          ),

          // ── 2. CONTENU DU QUIZ DÉFILABLE EN TOUTE FLUIDITÉ ──
          SafeArea(
            child: Column(
              children: [
                // TOP BAR HUD (Trésorerie 500 +, Niveau 1, Pause)
                _buildTopBarHUD(isCompact: isCompact, isNarrow: isNarrow),

                // TIMER CIRCULAIRE 30s & BARRE DE PROGRESSION 1/10
                _buildTimerEtProgression(
                    isCompact: isCompact, isVeryCompact: isVeryCompact),

                // CORPS DÉFILABLE : SCÈNE VISUELLE, QUESTION, OPTIONS, FEEDBACK
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      isNarrow ? 12 : 18,
                      isCompact ? 2 : 6,
                      isNarrow ? 12 : 18,
                      isCompact ? 8 : 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // SCÈNE VISUELLE / EMPLACEMENT ILLUSTRATION HD & ZOOM
                        _buildEmplacementIllustration(
                          q,
                          imagePath,
                          isCompact: isCompact,
                          isVeryCompact: isVeryCompact,
                        ),
                        SizedBox(height: isCompact ? 10 : 12),

                        // CARTE DE QUESTION IVOIRE AVEC CRÊTE VÉGÉTALE
                        _buildCarteQuestion(
                          q,
                          isCompact: isCompact,
                          isVeryCompact: isVeryCompact,
                          isNarrow: isNarrow,
                        ),
                        SizedBox(height: isCompact ? 10 : 14),

                        // LES 4 OPTIONS CAPSULES AVEC PASTILLES THÉMATIQUES
                        _buildOptionsCapsules(q, isCompact: isCompact),
                        SizedBox(height: isCompact ? 6 : 10),

                        // FICHE FEEDBACK AGRONOMIQUE (SI RÉPONDU)
                        if (_repondu) _buildFicheFeedback(q),
                      ],
                    ),
                  ),
                ),

                // BARRE D'ACTIONS INFÉRIEURE (JOKER INDICE & VALIDER >)
                _buildBottomActionBar(isCompact: isCompact, isNarrow: isNarrow),
              ],
            ),
          ),

          // ── 3. ANIMATION FLOTTANTE DE GAIN D'ARGENT (+5 000 FCFA) ──
          if (_afficherGainMonnaie)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _coinAnimController,
                  builder: (context, _) => _buildGainMonnaie(
                    _coinAnimController.value,
                    _gainDepart!,
                    _gainArrivee!,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Centre d'un widget repéré par [cle], exprimé dans le repère de la scène.
  Offset? _centreDans(GlobalKey cle) {
    final box = cle.currentContext?.findRenderObject() as RenderBox?;
    final scene = _cleScene.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || scene == null || !box.attached) return null;
    return box.localToGlobal(box.size.center(Offset.zero), ancestor: scene);
  }

  // Réaction du badge trésorerie à l'arrivée des pièces (fin de l'animation) :
  // pulsation pour un gain, tremblement rouge pour une perte.
  Widget _reactionTresorerie(Widget badge) {
    if (!_afficherGainMonnaie) return badge;
    final double p =
        ((_coinAnimController.value - 0.45) / 0.55).clamp(0.0, 1.0);
    final double bosse = math.sin(p * math.pi);
    if (!_animPerte) {
      return Transform.scale(scale: 1 + 0.16 * bosse, child: badge);
    }
    return Transform.translate(
      offset: Offset(7 * bosse * math.sin(p * math.pi * 8), 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF1744).withValues(alpha: 0.75 * bosse),
              blurRadius: 16,
              spreadRadius: 1,
            ),
          ],
        ),
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(
            const Color(0xFFD50000).withValues(alpha: 0.55 * bosse),
            BlendMode.srcATop,
          ),
          child: badge,
        ),
      ),
    );
  }

  // Gain / perte d'argent : « +5 000 FCFA » (doré) ou « −3 000 FCFA » (rouge)
  // jaillit du bouton Valider, puis une file de pièces vole en courbe jusqu'au
  // badge trésorerie en haut.
  Widget _buildGainMonnaie(double t, Offset depart, Offset arrivee) {
    final bool perte = _animPerte;
    final int nbPieces = perte ? 6 : 10;
    final List<Color> couleursPiece = perte
        ? const [Color(0xFFFF8A80), Color(0xFFE53935), Color(0xFF7F0000)]
        : const [Color(0xFFFFF59D), Color(0xFFFFB300), Color(0xFFE65100)];
    final Color lueur =
        perte ? const Color(0xFFFF1744) : const Color(0xFFFFC107);
    const double tailleP = 24;
    final List<Widget> pieces = [];

    for (int i = 0; i < nbPieces; i++) {
      final double debut = i * 0.045;
      final double brut = ((t - debut) / 0.55).clamp(0.0, 1.0);
      if (brut <= 0 || brut >= 1) continue;
      final double p = Curves.easeInOutCubic.transform(brut);

      // Courbe de Bézier quadratique, alternée à gauche/droite pour un effet de gerbe.
      final Offset milieu = Offset.lerp(depart, arrivee, 0.5)!;
      final double cote = (i.isEven ? 1 : -1) * (70.0 + (i % 3) * 30);
      final Offset controle = milieu + Offset(cote, 40);
      final double u = 1 - p;
      final Offset pos =
          depart * (u * u) + controle * (2 * u * p) + arrivee * (p * p);

      final double echelle =
          brut < 0.2 ? 0.5 + 2.75 * brut : 1.05 - 0.45 * ((brut - 0.2) / 0.8);
      final double flip = math.cos(brut * math.pi * 5 + i).abs() * 0.8 + 0.2;

      pieces.add(Positioned(
        left: pos.dx - tailleP / 2,
        top: pos.dy - tailleP / 2,
        child: Opacity(
          opacity: brut > 0.9 ? (1 - brut) * 10 : 1,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(echelle * flip, echelle, 1),
            child: Container(
              width: tailleP,
              height: tailleP,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: couleursPiece,
                ),
                border: Border.all(color: const Color(0xFFFFF8E1), width: 1.2),
                boxShadow: [
                  BoxShadow(
                      color: lueur.withValues(alpha: 0.7), blurRadius: 10),
                ],
              ),
              child: Icon(
                perte ? Icons.remove_rounded : Icons.attach_money_rounded,
                size: 15,
                color: perte ? Colors.white : const Color(0xFF6D3B00),
              ),
            ),
          ),
        ),
      ));
    }

    // Étiquette « +5 000 FCFA » : rebond au-dessus du bouton puis légère montée.
    final double apparition =
        Curves.elasticOut.transform((t / 0.35).clamp(0.0, 1.0));
    final double disparition = ((t - 0.45) / 0.2).clamp(0.0, 1.0);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top:
              depart.dy - 70 - 30 * Curves.easeOut.transform(t.clamp(0.0, 1.0)),
          child: Center(
            child: Opacity(
              opacity: 1 - disparition,
              child: Transform.scale(
                scale: apparition,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: perte
                            ? const [Color(0xFFFF5252), Color(0xFFC62828)]
                            : const [Color(0xFFFFD54F), Color(0xFFFFA000)]),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                          color: lueur.withValues(alpha: 0.8), blurRadius: 18),
                    ],
                  ),
                  child: Text(
                    perte ? '−3 000 FCFA' : '+5 000 FCFA',
                    style: GoogleFonts.poppins(
                      color: perte ? Colors.white : const Color(0xFF3E1F08),
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        ...pieces,
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  // 1. TOP BAR HUD (Pièces 500 +, Niveau 1, Pause)
  // ════════════════════════════════════════════════════════════
  Widget _buildTopBarHUD({bool isCompact = false, bool isNarrow = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 12 : 16,
        vertical: isCompact ? 4 : 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // BADGE PIÈCES D'OR (ex: 500 +)
          Container(
            padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0C4D28).withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF2E7D32), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  color: Color(0xFFFFD700),
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  '$_grainsTotal',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: Color(0xFF00E676),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.add_rounded,
                        size: 14, color: Color(0xFF0A2E14)),
                  ),
                ),
              ],
            ),
          ),

          // BADGE TRÉSORERIE DU PROJET (FCFA), distincte des pièces d'or
          Flexible(
            child: AnimatedBuilder(
              animation: _coinAnimController,
              builder: (_, enfant) => _reactionTresorerie(enfant!),
              child: Container(
                key: _cleTresorerie,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0C4D28).withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(24),
                  border:
                      Border.all(color: const Color(0xFF2E7D32), width: 1.2),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xFF00E676),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      // Le montant défile jusqu'à la nouvelle valeur après un gain/une perte.
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: _projet.tresorerieFCFA.toDouble()),
                        duration: const Duration(milliseconds: 1200),
                        curve: Curves.easeOutCubic,
                        builder: (_, valeur, __) => Text(
                          '${(valeur / 1000).toStringAsFixed(0)}k FCFA',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // BADGE NIVEAU (ex: Niveau 1)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF0C4D28).withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF2E7D32), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.eco_rounded,
                  color: Color(0xFF00E676),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  'Niveau ${widget.etapeNumero}',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),

          // BOUTON PAUSE CIRCULAIRE
          InkWell(
            onTap: _afficherDialoguePause,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF0C4D28).withValues(alpha: 0.88),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF2E7D32), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.pause_rounded, color: Colors.white, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 2. TIMER CIRCULAIRE 30s & BARRE DE PROGRESSION 1/10
  // ════════════════════════════════════════════════════════════
  Widget _buildTimerEtProgression(
      {bool isCompact = false, bool isVeryCompact = false}) {
    final double fractionTemps =
        (_secondesRestantes / _dureeMaxChrono).clamp(0.0, 1.0);
    final bool estAlerte = _secondesRestantes <= 5;
    final double timerSize = isVeryCompact ? 44 : (isCompact ? 50 : 78);

    final Widget timerWidget = SizedBox(
      width: timerSize,
      height: timerSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Disque d'arrière-plan opaque vert forêt sombre pour un contraste absolu
          Container(
            width: timerSize - 8,
            height: timerSize - 8,
            decoration: BoxDecoration(
              color: const Color(0xFF07331D),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF135A33),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.50),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
          ),
          // Anneau de piste sombre
          SizedBox(
            width: timerSize - 4,
            height: timerSize - 4,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: isCompact ? 4.0 : 5.5,
              valueColor: AlwaysStoppedAnimation<Color>(
                const Color(0xFF1B5E38).withValues(alpha: 0.6),
              ),
            ),
          ),
          // Arc de progression lumineux (Vert néon -> Rouge alerte)
          SizedBox(
            width: timerSize - 4,
            height: timerSize - 4,
            child: CircularProgressIndicator(
              value: fractionTemps,
              strokeWidth: isCompact ? 4.0 : 5.5,
              strokeCap: StrokeCap.round,
              valueColor: AlwaysStoppedAnimation<Color>(
                estAlerte ? const Color(0xFFFF5252) : const Color(0xFF00E676),
              ),
            ),
          ),
          // Centre : Icône chronomètre + Chiffre 30 avec ombre de contraste
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isCompact)
                Icon(
                  Icons.timer_outlined,
                  size: 15,
                  color: estAlerte
                      ? const Color(0xFFFF5252)
                      : const Color(0xFF76FF03),
                ),
              if (!isCompact) const SizedBox(height: 1),
              Text(
                _secondesRestantes.toString(),
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: isCompact ? 15 : 22,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                  shadows: const [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final Widget progressRow = Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 8,
              color: Colors.black.withValues(alpha: 0.40),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor:
                    ((_questionIndex + 1) / _questions.length).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF76FF03), Color(0xFF00E676)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00E676).withValues(alpha: 0.6),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${_questionIndex + 1} / ${_questions.length}',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    );

    // Sur écran court, on place le chrono et la barre de progression sur la même ligne
    // pour libérer ~65 px de hauteur verticale pour la question et les options.
    if (isCompact) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
        child: Row(
          children: [
            timerWidget,
            const SizedBox(width: 12),
            Expanded(child: progressRow),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      child: Column(
        children: [
          timerWidget,
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: progressRow,
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 3. EMPLACEMENT ILLUSTRATION HD & ZOOM INTERACTIF
  //    (Réponse concrète : où vont les images dans ce design)
  // ════════════════════════════════════════════════════════════
  Widget _buildEmplacementIllustration(
    QuestionQuiz q,
    String imagePath, {
    bool isCompact = false,
    bool isVeryCompact = false,
  }) {
    // Si la question possède une image spécifique (diagnostique, parcelle, ravageur, stade)
    final bool aImageSpecifique = q.imageDiagnostic != null ||
        (q.culture.toLowerCase().contains('tomate') &&
            q.id.startsWith('MAR_TOM_'));

    final double imageHeight = isVeryCompact
        ? 92
        : isCompact
            ? 112
            : (aImageSpecifique ? 160 : 130);

    return Container(
      height: imageHeight,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Image HD de la question
          Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Image.asset(
              widget.culture.imageHero,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFF1B3820),
                child: const Center(
                  child: Icon(Icons.nature_rounded,
                      color: Color(0xFF81C784), size: 48),
                ),
              ),
            ),
          ),

          // Léger voile dégradé pour faire ressortir les contrôles
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.40),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.60),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // Badge Thématique de l'étape
          Positioned(
            top: 8,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0C381E).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF00E676), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.agriculture_rounded,
                      size: 14, color: Color(0xFF00E676)),
                  const SizedBox(width: 4),
                  Text(
                    widget.culture.nom,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bouton Agrandir / Zoom en haut à droite
          Positioned(
            top: 8,
            right: 10,
            child: InkWell(
              onTap: () => _afficherImageEnGrand(imagePath),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white54, width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.zoom_in_rounded,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      'Agrandir',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bouton icône Lecture Vocale / Refuser la lecture TTS en bas à droite
          Positioned(
            bottom: 8,
            right: 10,
            child: Tooltip(
              message: _ttsActif
                  ? 'Couper la lecture vocale'
                  : 'Activer la lecture vocale',
              child: InkWell(
                onTap: _toggleTts,
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _ttsActif
                        ? const Color(0xFF0C381E).withValues(alpha: 0.90)
                        : const Color(0xFFB71C1C).withValues(alpha: 0.88),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _ttsActif
                          ? (_ttsEnLecture
                              ? const Color(0xFF00E676)
                              : const Color(0xFFFFD54F))
                          : Colors.white70,
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    _ttsActif
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    color: _ttsActif ? const Color(0xFFFFD54F) : Colors.white,
                    size: 19,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 4. CARTE DE QUESTION IVOIRE AVEC CRÊTE VÉGÉTALE
  // ════════════════════════════════════════════════════════════
  Widget _buildCarteQuestion(
    QuestionQuiz q, {
    bool isCompact = false,
    bool isVeryCompact = false,
    bool isNarrow = false,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Corps de la carte ivoire / crème
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            isNarrow ? 14 : 20,
            isCompact ? 18 : 26,
            isNarrow ? 14 : 20,
            isCompact ? 14 : 20,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8F2),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Sous-titre contexte éventuel
              if (q.contexte.isNotEmpty) ...[
                Text(
                  q.contexte,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF4A6B53),
                    fontSize: isCompact ? 10.5 : 11,
                    fontWeight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                SizedBox(height: isCompact ? 4 : 6),
              ],

              // Texte principal de la question
              Text(
                q.question,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: const Color(0xFF0C381E),
                  fontSize: isVeryCompact ? 14 : (isCompact ? 15 : 17),
                  fontWeight: FontWeight.w800,
                  height: isCompact ? 1.28 : 1.35,
                ),
              ),
            ],
          ),
        ),

        // Crête végétale arrondie au sommet de la carte
        Positioned(
          top: -14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8F2),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 6,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: const Icon(
              Icons.eco_rounded,
              color: Color(0xFF43A047),
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  // 5. LES 4 OPTIONS CAPSULES AVEC PASTILLES CIRCULAIRES
  // ════════════════════════════════════════════════════════════
  Widget _buildOptionsCapsules(QuestionQuiz q, {bool isCompact = false}) {
    // 4 Icônes thématiques agricoles pour les pastilles circulaires
    const List<IconData> iconesOptions = [
      Icons.grass_rounded, // 1. Agriculture / Végétal
      Icons.pets_rounded, // 2. Élevage / Faune
      Icons.water_drop_rounded, // 3. Pêche / Eau
      Icons.shopping_cart_rounded, // 4. Commerce / Marché
    ];

    return Column(
      children: List.generate(q.options.length, (i) {
        final opt = q.options[i];
        final bool estEliminee = _optionsElimineesParIndice.contains(i);
        final bool estSelectionnee = (_optionSelectionnee == i);

        if (estEliminee) return const SizedBox.shrink();

        // Couleurs par défaut (Ivoire / Crème propre)
        Color fond = const Color(0xFFF5F7EE);
        Color bordure = Colors.transparent;
        Color couleurTexte = const Color(0xFF0C381E);
        Color couleurPastille = const Color(0xFF2E7D32);
        IconData iconePastille = iconesOptions[i % iconesOptions.length];

        if (_repondu) {
          if (opt.correct) {
            fond = const Color(0xFFE8F5E9);
            bordure = const Color(0xFF2E7D32);
            couleurPastille = const Color(0xFF2E7D32);
            iconePastille = Icons.check_rounded;
          } else if (estSelectionnee) {
            fond = const Color(0xFFFFEBEE);
            bordure = const Color(0xFFD32F2F);
            couleurPastille = const Color(0xFFD32F2F);
            iconePastille = Icons.close_rounded;
          }
        } else if (estSelectionnee) {
          fond = const Color(0xFFE8F5E9);
          bordure = const Color(0xFF43A047);
          couleurPastille = const Color(0xFF1B5E20);
        }

        return Padding(
          padding: EdgeInsets.only(bottom: isCompact ? 7 : 10),
          child: InkWell(
            onTap: _repondu ? null : () => _selectionnerOption(i),
            borderRadius: BorderRadius.circular(30),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 8 : 10,
                vertical: isCompact ? 6 : 8,
              ),
              decoration: BoxDecoration(
                color: fond,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: bordure,
                  width: estSelectionnee ? 2.2 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: estSelectionnee && !_repondu
                        ? const Color(0xFF43A047).withValues(alpha: 0.35)
                        : Colors.black.withValues(alpha: 0.15),
                    blurRadius: estSelectionnee ? 10 : 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Pastille Circulaire Verte avec Icône
                  Container(
                    width: isCompact ? 36 : 44,
                    height: isCompact ? 36 : 44,
                    decoration: BoxDecoration(
                      color: couleurPastille,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: couleurPastille.withValues(alpha: 0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        iconePastille,
                        color: Colors.white,
                        size: isCompact ? 18 : 22,
                      ),
                    ),
                  ),
                  SizedBox(width: isCompact ? 10 : 14),

                  // Texte de l'option de réponse
                  Expanded(
                    child: Text(
                      opt.texte,
                      style: GoogleFonts.poppins(
                        color: couleurTexte,
                        fontSize: isCompact ? 13.5 : 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  if (_repondu && opt.correct)
                    const Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: Icon(Icons.check_circle_rounded,
                          color: Color(0xFF2E7D32), size: 24),
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 6. FICHE FEEDBACK AGRONOMIQUE
  // ════════════════════════════════════════════════════════════
  Widget _buildFicheFeedback(QuestionQuiz q) {
    final bool estCorrect = _optionSelectionnee != null &&
        _optionSelectionnee! >= 0 &&
        _optionSelectionnee! < q.options.length &&
        q.options[_optionSelectionnee!].correct;

    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: estCorrect ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: estCorrect ? const Color(0xFF00E676) : const Color(0xFFFF5252),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                estCorrect ? Icons.check_circle_rounded : Icons.warning_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  estCorrect
                      ? 'Excellente analyse ! (+15 XP, +5 000 FCFA)'
                      : 'Erreur technique (-1 Coeur, Santé -5%)',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            q.explicationReelle,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 7. BARRE D'ACTIONS INFÉRIEURE (Joker Indice & Valider >)
  // ════════════════════════════════════════════════════════════
  Widget _buildBottomActionBar(
      {bool isCompact = false, bool isNarrow = false}) {
    final bool peutValider = (_optionSelectionnee != null);
    final double barHeight = isCompact ? 46 : 54;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 14 : 20,
        vertical: isCompact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF091C10).withValues(alpha: 0.90),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: const Color(0xFF1B4D28), width: 1),
      ),
      child: Row(
        children: [
          // BOUTON JOKER INDICE (Ampoule circulaire)
          InkWell(
            onTap: _indiceUtilise || _repondu ? null : _utiliserIndice,
            borderRadius: BorderRadius.circular(30),
            child: Container(
              width: barHeight,
              height: barHeight,
              decoration: BoxDecoration(
                color: const Color(0xFF0C4D28).withValues(alpha: 0.90),
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      _indiceUtilise ? Colors.white24 : const Color(0xFF00E676),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.lightbulb_rounded,
                  color:
                      _indiceUtilise ? Colors.white38 : const Color(0xFFFFD54F),
                  size: isCompact ? 22 : 26,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // GRAND BOUTON CAPSULE "VALIDER >" / "SUIVANT >"
          Expanded(
            child: SizedBox(
              key: _cleBoutonValider,
              height: barHeight,
              child: InkWell(
                onTap: _repondu
                    ? _passerQuestionSuivante
                    : (peutValider ? () => _validerChoix() : null),
                borderRadius: BorderRadius.circular(30),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _repondu
                          ? [const Color(0xFF00E676), const Color(0xFF1B5E20)]
                          : (peutValider
                              ? [
                                  const Color(0xFF52C41A),
                                  const Color(0xFF2E7D32)
                                ]
                              : [
                                  const Color(0xFF52C41A)
                                      .withValues(alpha: 0.4),
                                  const Color(0xFF2E7D32).withValues(alpha: 0.4)
                                ]),
                    ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: peutValider
                        ? [
                            BoxShadow(
                              color: const Color(0xFF2E7D32)
                                  .withValues(alpha: 0.5),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _repondu
                            ? (_questionIndex + 1 < _questions.length
                                ? 'Suivant'
                                : 'Terminer')
                            : 'Valider',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
