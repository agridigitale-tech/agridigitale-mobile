import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/quiz_game_models.dart';
import '../../services/quiz_game_service.dart';
import '../../services/quiz_sound_service.dart';
import 'quiz_roadmap_screen.dart';

/// Écran de sélection des cultures : bannière illustrée, cartes à image intégrée
/// et bouton de lancement fixe en bas.
class QuizSpeculationCatalogScreen extends StatefulWidget {
  final FiliereType filiere;

  const QuizSpeculationCatalogScreen({
    super.key,
    required this.filiere,
  });

  @override
  State<QuizSpeculationCatalogScreen> createState() => _QuizSpeculationCatalogScreenState();
}

class _QuizSpeculationCatalogScreenState extends State<QuizSpeculationCatalogScreen> {
  final _gameService = QuizGameService();
  late FiliereType? _filiereFiltre;
  String _statutFiltre = 'Tous'; // 'Tous', 'En cours', 'Terminés'
  CultureSpeculation? _cultureSelectionnee;
  int _grainsTotal = 1500;
  int _xpTotal = 350;

  @override
  void initState() {
    super.initState();
    _filiereFiltre = widget.filiere;
    QuizSoundService().playFiliereBgm(widget.filiere);
    final culturesFiliere = CultureSpeculation.parFiliere(widget.filiere);
    if (culturesFiliere.isNotEmpty) {
      _cultureSelectionnee = culturesFiliere.first;
    } else {
      _cultureSelectionnee = CultureSpeculation.toutes.first;
    }
    _chargerSoldeJoueur();
    _gameService.changeNotifier.addListener(_chargerSoldeJoueur);
  }

  Future<void> _chargerSoldeJoueur() async {
    final grains = await _gameService.getTotalGrains();
    final xp = await _gameService.getXPTotal();
    if (mounted) {
      setState(() {
        _grainsTotal = grains;
        _xpTotal = xp;
      });
    }
  }

  @override
  void dispose() {
    _gameService.changeNotifier.removeListener(_chargerSoldeJoueur);
    QuizSoundService().revenirSonHabituel();
    super.dispose();
  }

  void _afficherDetailSolde() {
    HapticFeedback.lightImpact();
    final grade = GradeJoueur.gradeActuel(_xpTotal);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0F381E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFFB300),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.monetization_on_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Trésorerie & Points',
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF00E676).withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text('$_grainsTotal', style: GoogleFonts.poppins(color: const Color(0xFFFFD54F), fontWeight: FontWeight.w900, fontSize: 18)),
                      Text('Pièces d\'or', style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                  Container(width: 1, height: 32, color: Colors.white24),
                  Column(
                    children: [
                      Text('$_xpTotal XP', style: GoogleFonts.poppins(color: const Color(0xFF00E676), fontWeight: FontWeight.w900, fontSize: 18)),
                      Text(grade.titre, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Gagnez des pièces d\'or et de l\'XP en réussissant les étapes de vos cultures et les missions de crise !',
              style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12, height: 1.4),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00C853),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text('Compris', style: GoogleFonts.poppins(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _lancerSimulation(CultureSpeculation culture) async {
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizRoadmapScreen(culture: culture),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Liste des cultures selon la filière sélectionnée
    final List<CultureSpeculation> culturesBase = _filiereFiltre == null
        ? CultureSpeculation.toutes
        : CultureSpeculation.parFiliere(_filiereFiltre!);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isCompact = constraints.maxHeight < 680;
        final bool isNarrow = constraints.maxWidth < 365;
        final double heroHeight = math.min(
          constraints.maxWidth * (600 / 941),
          constraints.maxHeight * (isCompact ? 0.28 : 0.34),
        );

        return PopScope(
          canPop: true,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) {
              QuizSoundService().revenirSonHabituel();
            }
          },
          child: Scaffold(
            backgroundColor: const Color(0xFF397D0A),
            body: Stack(
            fit: StackFit.expand,
            children: [
              // La photo de culture reste visible à travers la couche de verre.
              Positioned.fill(
                child: Image.asset(
                  'assets/images/designquizz/speculations_background.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                ),
              ),

              // Légère teinte verte pour garder la palette du catalogue.
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x080C5C16),
                        Color(0x1A155F0A),
                        Color(0x33145A08),
                      ],
                    ),
                  ),
                ),
              ),

              // Le bandeau et le catalogue défilent ensemble, comme une page produit.
              Positioned.fill(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: isCompact ? 92 : 112),
                    child: Column(
                      children: [
                        Container(
                          width: constraints.maxWidth,
                          height: heroHeight + MediaQuery.paddingOf(context).top * 0.45,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF1982D3), Color(0xFF39A3EB)],
                            ),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Recadre le haut de la bannière pour masquer les boutons statiques
                              // et laisser nos vrais boutons bien cadrés sous la barre d'état.
                              Positioned.fill(
                                top: MediaQuery.paddingOf(context).top * 0.45,
                                child: ClipRect(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    heightFactor: 0.83,
                                    child: Image.asset(
                                      'assets/images/designquizz/speculations_hero_banner.webp',
                                      width: constraints.maxWidth,
                                      fit: BoxFit.cover,
                                      alignment: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                              ),
                              // Vrais boutons Retour (bien cadré) & Pièces d'or fonctionnel
                              SafeArea(
                                bottom: false,
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    isNarrow ? 12 : 16,
                                    8,
                                    isNarrow ? 12 : 16,
                                    0,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Material(
                                        color: Colors.white,
                                        shape: const CircleBorder(),
                                        elevation: 4,
                                        child: InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            Navigator.pop(context);
                                          },
                                          child: const SizedBox(
                                            width: 42,
                                            height: 42,
                                            child: Icon(
                                              Icons.arrow_back_rounded,
                                              color: Color(0xFF0C381E),
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: _afficherDetailSolde,
                                        borderRadius: BorderRadius.circular(24),
                                        child: Container(
                                          padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [Color(0xFF0D5C2B), Color(0xFF1B7A3D)],
                                            ),
                                            borderRadius: BorderRadius.circular(24),
                                            border: Border.all(
                                              color: const Color(0xFF76FF03).withValues(alpha: 0.55),
                                              width: 1.5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.25),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 26,
                                                height: 26,
                                                decoration: const BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  gradient: LinearGradient(
                                                    colors: [Color(0xFFFFE082), Color(0xFFFFA000)],
                                                    begin: Alignment.topLeft,
                                                    end: Alignment.bottomRight,
                                                  ),
                                                ),
                                                child: const Center(
                                                  child: Icon(
                                                    Icons.monetization_on_rounded,
                                                    color: Colors.white,
                                                    size: 16,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '$_grainsTotal',
                                                style: GoogleFonts.poppins(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 24,
                                                height: 24,
                                                decoration: const BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Color(0xFF52C41A),
                                                ),
                                                child: const Icon(
                                                  Icons.add_rounded,
                                                  color: Colors.white,
                                                  size: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              width: constraints.maxWidth,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x55DDF5B7),
                                    Color(0x3D8CCB38),
                                    Color(0x2781B72F),
                                  ],
                                ),
                                border: Border(
                                  top: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.34),
                                    width: 1,
                                  ),
                                ),
                              ),
                              padding: EdgeInsets.fromLTRB(
                                isNarrow ? 14 : 18,
                                isCompact ? 10 : 12,
                                isNarrow ? 14 : 18,
                                16,
                              ),
                              child: _buildCulturesList(
                                culturesBase,
                                isCompact: isCompact,
                                isNarrow: isNarrow,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bouton principal fixe au bas de l'écran.
              Positioned(
                left: isNarrow ? 16 : 24,
                right: isNarrow ? 16 : 24,
                bottom: isCompact ? 10 : 16,
                child: SafeArea(
                  top: false,
                  child: _buildBoutonCommencer(isCompact: isCompact),
                ),
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  // ════════════════════════════════════════════════════════════
  // 1. TOP BAR : BOUTON RETOUR & JETONS D'OR
  // ════════════════════════════════════════════════════════════
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Bouton retour circulaire blanc
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
              borderRadius: BorderRadius.circular(30),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: Color(0xFF0C381E),
                  size: 24,
                ),
              ),
            ),
          ),

          // Badge Trésorerie (Pièces d'or 500 +)
          Container(
            padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0C4D28),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0C4D28).withValues(alpha: 0.30),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFB300),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.monetization_on_rounded,
                      color: Color(0xFF6A4C00),
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '500',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 2. EN-TÊTE HERO : "CHOISISSEZ VOTRE PROJET DE CULTURE"
  // ════════════════════════════════════════════════════════════
  Widget _buildHeroHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF0C4D28).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: Color(0xFF0C4D28),
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'CATALOGUE DES CULTURES',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0C4D28),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Text(
          'Choisissez votre\nprojet de culture',
          style: GoogleFonts.poppins(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF072C15),
            height: 1.15,
            letterSpacing: -0.5,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          'Explorez, apprenez et développez votre exploitation agricole.',
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF2C5535),
            height: 1.3,
          ),
        ),

        const SizedBox(height: 10),

        Container(
          width: 48,
          height: 3.5,
          decoration: BoxDecoration(
            color: const Color(0xFF0C4D28),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  // 3. ONGLETS DE FILIÈRES HORIZONTAUX
  // ════════════════════════════════════════════════════════════
  Widget _buildFiliereTabs() {
    final tabs = [
      (label: 'Toutes (14)', filiere: null),
      (label: 'Maraîchage', filiere: FiliereType.maraichage),
      (label: 'Vivrier', filiere: FiliereType.vivrier),
      (label: 'Médicinales', filiere: FiliereType.medicinales),
      (label: 'Pérennes', filiere: FiliereType.perennes),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: tabs.map((t) {
          final bool estActif = _filiereFiltre == t.filiere;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (t.filiere != null) {
                    QuizSoundService().playFiliereBgm(t.filiere!);
                  } else {
                    QuizSoundService().revenirSonHabituel();
                  }
                  setState(() {
                    _filiereFiltre = t.filiere;
                    final list = _filiereFiltre == null
                        ? CultureSpeculation.toutes
                        : CultureSpeculation.parFiliere(_filiereFiltre!);
                    if (list.isNotEmpty && !_contientCulture(list, _cultureSelectionnee)) {
                      _cultureSelectionnee = list.first;
                    }
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: estActif ? const Color(0xFF0C4D28) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: estActif ? const Color(0xFF0C4D28) : const Color(0xFFE2EFE2),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    t.label,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: estActif ? FontWeight.w700 : FontWeight.w500,
                      color: estActif ? Colors.white : const Color(0xFF072C15),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  bool _contientCulture(List<CultureSpeculation> list, CultureSpeculation? c) {
    if (c == null) return false;
    return list.any((item) => item.id == c.id);
  }

  // ════════════════════════════════════════════════════════════
  // 4. CHIPS DE STATUT (TOUS, EN COURS, TERMINÉS)
  // ════════════════════════════════════════════════════════════
  Widget _buildStatutFilterChips() {
    return Row(
      children: ['Tous', 'En cours', 'Terminés'].map((s) {
        final bool actif = _statutFiltre == s;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _statutFiltre = s);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: actif ? const Color(0xFF0C4D28).withValues(alpha: 0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: actif ? const Color(0xFF0C4D28) : Colors.black12,
                  width: 1,
                ),
              ),
              child: Text(
                s,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
                  color: actif ? const Color(0xFF0C4D28) : const Color(0xFF4C6D56),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 5. LISTE DES CARTES DE SPÉCULATIONS (CAPSULE UNIQUE SANS SOUS-CARTE)
  // ════════════════════════════════════════════════════════════
  Widget _buildCulturesList(
    List<CultureSpeculation> cultures, {
    bool isCompact = false,
    bool isNarrow = false,
  }) {
    return Column(
      children: cultures.map((culture) {
        return Padding(
          padding: EdgeInsets.only(bottom: isCompact ? 9 : 12),
          child: _buildCultureCard(
            culture,
            isCompact: isCompact,
            isNarrow: isNarrow,
          ),
        );
      }).toList(),
    );
  }

  String _imagePourCarte(CultureSpeculation culture) {
    switch (culture.id) {
      case 'mais_hybride':
        return 'assets/images/designquizz/heros/mais_hybride.webp';
      case 'riz_irrigue':
        return 'assets/images/designquizz/heros/riz_irrigue.webp';
      case 'coton':
        return 'assets/images/cereales/coton.jpg';
      case 'soja':
        return 'assets/images/cereales/soja.jpeg';
      default:
        return culture.imageHero;
    }
  }

  Widget _buildCultureCard(
    CultureSpeculation culture, {
    bool isCompact = false,
    bool isNarrow = false,
  }) {
    final double cardHeight = isCompact ? 72 : 82;
    final double imageWidth = isNarrow ? 96 : (isCompact ? 104 : 116);
    final Color couleurDifficulte = culture.difficulteLabel == 'Facile'
        ? const Color(0xFF2E7D32)
        : culture.difficulteLabel == 'Moyen'
            ? const Color(0xFFE65100)
            : const Color(0xFFC62828);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _cultureSelectionnee = culture;
          });
          _lancerSimulation(culture);
        },
        borderRadius: BorderRadius.circular(34),
        child: Container(
          height: cardHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF143C08).withValues(alpha: 0.22),
                blurRadius: 13,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.42, 0.76, 1.0],
                    colors: [
                      Color(0xF2FFFEF5),
                      Color(0xD9FFFAE8),
                      Color(0x66FFFFFF),
                      Color(0x00FFFFFF),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.72),
                    width: 1.2,
                  ),
                ),
                child: Row(
            children: [
              // 1. Visuel de la culture intégré directement au bord gauche de la capsule (PAS de boîte interne !)
              ClipPath(
                clipper: _CultureCardImageClipper(),
                child: SizedBox(
                  width: imageWidth,
                  height: cardHeight,
                  child: Image.asset(
                    _imagePourCarte(culture),
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFE8F5E9),
                      child: const Center(
                        child: Icon(Icons.eco_rounded, size: 36, color: Color(0xFF2E7D32)),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // 2. Texte épuré (Nom + Indicateurs sans sous-boîtes !)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Nom de la culture en grand et gras
                    Text(
                      culture.nom,
                      style: GoogleFonts.poppins(
                        fontSize: isCompact ? 16.5 : 19,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF072C15),
                        height: 1.15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    SizedBox(height: isCompact ? 3 : 5),

                    // Ligne indicateurs épurée : Difficulté | Points
                    Row(
                      children: [
                        Icon(
                          Icons.insights_rounded,
                          size: isCompact ? 15 : 17,
                          color: couleurDifficulte,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            culture.difficulteLabel,
                            style: GoogleFonts.poppins(
                              fontSize: isCompact ? 11.5 : 12.5,
                              fontWeight: FontWeight.w600,
                              color: couleurDifficulte,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // Séparateur vertical
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: isNarrow ? 5 : 8),
                          child: Container(
                            width: 1,
                            height: 12,
                            color: Colors.black26,
                          ),
                        ),

                        Icon(
                          Icons.emoji_events_rounded,
                          size: isCompact ? 15 : 17,
                          color: const Color(0xFF2E7D32),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${culture.pointsReward} pts',
                            style: GoogleFonts.poppins(
                              fontSize: isCompact ? 11.5 : 12.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF2E7D32),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 6),

              // 3. Bouton circulaire fléché >
              Padding(
                padding: EdgeInsets.only(right: isNarrow ? 8 : 12),
                child: Container(
                  width: isCompact ? 34 : 38,
                  height: isCompact ? 34 : 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE1F3DF),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: isCompact ? 24 : 28,
                    color: const Color(0xFF0C4D28),
                  ),
                ),
              ),
            ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 6. BOUTON PRIMAIRE INFÉRIEUR : "COMMENCER LE QUIZ >"
  // ════════════════════════════════════════════════════════════
  Widget _buildBoutonCommencer({bool isCompact = false}) {
    final cultureChoisie = _cultureSelectionnee ?? CultureSpeculation.toutes.first;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _lancerSimulation(cultureChoisie),
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: isCompact ? 50 : 58,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0D4F28), Color(0xFF08331A)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFF70B92A), width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0D4F28).withValues(alpha: 0.42),
                blurRadius: 17,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.rocket_launch_rounded,
                color: Colors.white,
                size: isCompact ? 22 : 26,
              ),
              const SizedBox(width: 10),
              Text(
                'Commencer le quiz',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: isCompact ? 15.5 : 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CultureCardImageClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final double r = size.height * 0.34;
    return Path()
      ..moveTo(r, 0)
      ..lineTo(size.width * 0.68, 0)
      ..cubicTo(
        size.width * 0.98,
        size.height * 0.12,
        size.width * 0.76,
        size.height * 0.80,
        size.width * 0.98,
        size.height,
      )
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
