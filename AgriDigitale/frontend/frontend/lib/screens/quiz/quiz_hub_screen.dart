import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/quiz_game_models.dart';
import '../../services/quiz_game_service.dart';
import '../../services/quiz_sound_service.dart';
import 'quiz_competition_stats_modal.dart';
import 'quiz_speculation_catalog_screen.dart';

/// Peintre personnalisé pour la courbe verte dynamique sous le slogan
class SloganCurvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2E7D32)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height * 0.7);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height * 1.15,
      size.width,
      size.height * 0.2,
    );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Modèle pour les 4 filières officielles de cultures agricoles
class DomaineCulture {
  final FiliereType filiere;
  final String niveau;
  final String titreLigne1;
  final String titreLigne2;
  final String image;
  final IconData icone;
  final String duree;
  final int nbCultures;
  final Color couleurFond;
  final Color couleurAccent;
  final Color couleurBadge;

  const DomaineCulture({
    required this.filiere,
    required this.niveau,
    required this.titreLigne1,
    required this.titreLigne2,
    required this.image,
    required this.icone,
    required this.duree,
    required this.nbCultures,
    required this.couleurFond,
    required this.couleurAccent,
    required this.couleurBadge,
  });
}

/// Écran 1 : Hub de Présentation des Filières Agricoles
/// - Arrière-plan panoramique avec ciel ensoleillé, collines verdoyantes, tracteur et arbre
/// - Top Bar : Bouton Menu circulaire blanc (ouvre le Drawer latéral) & Badge "Niveau 1 v"
/// - Grand Titre Hero : "Projets Agricoles" + "Innover • Produire • Prospérer" avec courbe verte
/// - Bannières horizontales panoramiques des 4 filières réelles :
///   * Niveau 1 : Maraîchage de contre-saison (30 jours | 5 spéculations)
///   * Niveau 2 : Cultures Vivrières & céréalières (45 jours | 5 spéculations)
///   * Niveau 3 : Plantes Médicinales & aromatiques (60 jours | 4 spéculations)
///   * Niveau 4 : Cultures Pérennes & de rente (90 jours | 4 spéculations — Cacao, Café, Palmier, Anacarde)
/// - Menu latéral complet (Drawer) regroupant Accueil, Mes Projets, Notifications et Profil
class QuizHubScreen extends StatefulWidget {
  const QuizHubScreen({super.key});

  @override
  State<QuizHubScreen> createState() => QuizHubScreenState();
}

class QuizHubScreenState extends State<QuizHubScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _service = QuizGameService();

  // Les 4 Filières de cultures réelles de l'application
  final List<DomaineCulture> _domaines = const [
    DomaineCulture(
      filiere: FiliereType.maraichage,
      niveau: 'Niveau 1',
      titreLigne1: 'Maraîchage',
      titreLigne2: 'de contre-saison',
      image: 'assets/images/designquizz/filieres/filiere_maraichage.webp',
      icone: Icons.eco_rounded,
      duree: '30 jours',
      nbCultures: 5,
      couleurFond: Color(0xFF16430B),
      couleurAccent: Color(0xFF00E676),
      couleurBadge: Color(0x334CAF50),
    ),
    DomaineCulture(
      filiere: FiliereType.vivrier,
      niveau: 'Niveau 2',
      titreLigne1: 'Cultures Vivrières',
      titreLigne2: '& céréalières',
      image: 'assets/images/designquizz/filieres/filiere_vivrier.webp',
      icone: Icons.grass_rounded,
      duree: '45 jours',
      nbCultures: 5,
      couleurFond: Color(0xFF295907),
      couleurAccent: Color(0xFFFFD54F),
      couleurBadge: Color(0x338BC34A),
    ),
    DomaineCulture(
      filiere: FiliereType.medicinales,
      niveau: 'Niveau 3',
      titreLigne1: 'Plantes Médicinales',
      titreLigne2: '& aromatiques',
      image: 'assets/images/designquizz/filieres/filiere_medicinales.webp',
      icone: Icons.spa_rounded,
      duree: '60 jours',
      nbCultures: 4,
      couleurFond: Color(0xFF18533C),
      couleurAccent: Color(0xFF1DE9B6),
      couleurBadge: Color(0x3326A69A),
    ),
    DomaineCulture(
      filiere: FiliereType.perennes,
      niveau: 'Niveau 4',
      titreLigne1: 'Cultures Pérennes',
      titreLigne2: '& de rente',
      image: 'assets/images/designquizz/filieres/filiere_perennes.webp',
      icone: Icons.park_rounded,
      duree: '90 jours',
      nbCultures: 4,
      couleurFond: Color(0xFF4A4008),
      couleurAccent: Color(0xFFFFB74D),
      couleurBadge: Color(0x33D4E157),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _service.actualiserStreak();
    // Rétablit l'ambiance sonore habituelle dès l'affichage du Hub des Projets Agricoles
    QuizSoundService().revenirSonHabituel();
  }

  void recharger() {
    if (mounted) {
      QuizSoundService().revenirSonHabituel();
      setState(() {});
    }
  }

  void _ouvrirStatsModal() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QuizCompetitionStatsModal(),
    );
  }

  void _ouvrirCatalogue([FiliereType? filiere]) async {
    HapticFeedback.lightImpact();
    final filiereChoisie = filiere ?? FiliereType.maraichage;

    // Déclenche instantanément les sons caractéristiques de la filière sélectionnée (Maraîchage, Vivrier, etc.)
    await QuizSoundService().playFiliereBgm(filiereChoisie);

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizSpeculationCatalogScreen(
          filiere: filiereChoisie,
        ),
      ),
    );

    // Dès qu'on quitte la filière et qu'on revient sur la page des Projets Agricoles :
    // On rétablit automatiquement le son habituel relaxant
    if (mounted) {
      await QuizSoundService().revenirSonHabituel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final double usableHeight = size.height - MediaQuery.paddingOf(context).vertical;
    final bool isCompact = usableHeight < 680;
    final bool isNarrow = size.width < 365;

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(),
      backgroundColor: const Color(0xFFD6E7D3),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. ARRIÈRE-PLAN HERO OFFICIEL (Tracteur, Arbre, Collines, Ciel bleu) ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: (size.height * 0.52).clamp(280.0, 480.0),
            child: Image.asset(
              'assets/images/designquizz/hub_background.webp',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),

          // ── 2. FONDU DÉGRADÉ DOUX VERT NATUREL ──
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.22, 0.38, 0.60, 1.0],
                  colors: [
                    Colors.transparent,
                    Color(0x22C2DEC0),
                    Color(0x99D6E7D3),
                    Color(0xFFD6E7D3),
                    Color(0xFFC7DCC4),
                  ],
                ),
              ),
            ),
          ),

          // ── 3. CONTENU SCROLLABLE ──
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Header (Bouton Hamburger & Badge Niveau)
                _buildTopBar(isCompact: isCompact),

                // Corps défilant
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(0, isCompact ? 4 : 10, 0, isCompact ? 20 : 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Grand Titre Hero "Projets Agricoles" + Slogan souligné
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: isNarrow ? 16 : 20),
                          child: _buildHeroTitle(isCompact: isCompact, isNarrow: isNarrow),
                        ),

                        SizedBox(height: isCompact ? 14 : 24),

                        // Liste des 4 bannières plein-écran de filières
                        _buildDomainesList(_domaines, isCompact: isCompact, isNarrow: isNarrow),
                      ],
                    ),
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
  // 1. TOP BAR : MENU HAMBURGER & BADGE NIVEAU 1
  // ════════════════════════════════════════════════════════════
  Widget _buildTopBar({bool isCompact = false}) {
    final double btnSize = isCompact ? 40 : 46;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: isCompact ? 4 : 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Bouton Menu hamburger blanc circulaire
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                _scaffoldKey.currentState?.openDrawer();
              },
              borderRadius: BorderRadius.circular(30),
              child: Container(
                width: btnSize,
                height: btnSize,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.menu_rounded,
                  color: const Color(0xFF0C381E),
                  size: isCompact ? 22 : 26,
                ),
              ),
            ),
          ),

          // Badge Niveau 1 avec chevron bas
          GestureDetector(
            onTap: _ouvrirStatsModal,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF0D381E).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF2E7D32).withValues(alpha: 0.8),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.20),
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
                    size: 16,
                    color: Color(0xFF76FF03),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Niveau 1',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 2. HERO TITLE : "PROJETS AGRICOLES" & SOULIGNEMENT COURBÉ
  // ════════════════════════════════════════════════════════════
  Widget _buildHeroTitle({bool isCompact = false, bool isNarrow = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Projets',
          style: GoogleFonts.poppins(
            fontSize: isCompact ? 28 : (isNarrow ? 32 : 36),
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0C381E),
            height: 1.05,
            letterSpacing: -0.6,
          ),
        ),
        Text(
          'Agricoles',
          style: GoogleFonts.poppins(
            fontSize: isCompact ? 34 : (isNarrow ? 38 : 44),
            fontWeight: FontWeight.w900,
            color: const Color(0xFF0C381E),
            height: 1.05,
            letterSpacing: -1.0,
          ),
        ),
        SizedBox(height: isCompact ? 4 : 8),
        Text(
          'Innover • Produire • Prospérer',
          style: GoogleFonts.poppins(
            fontSize: isCompact ? 13 : 14.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1B4D2B),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        CustomPaint(
          size: Size(isCompact ? 120 : 140, 6),
          painter: SloganCurvePainter(),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  // 3. LISTE DES 4 FILIÈRES AGRICOLES (bannières plein écran)
  // ════════════════════════════════════════════════════════════
  Widget _buildDomainesList(
    List<DomaineCulture> domaines, {
    bool isCompact = false,
    bool isNarrow = false,
  }) {
    return Column(
      children: domaines
          .map(
            (domaine) => _buildDomaineSection(
              domaine,
              isCompact: isCompact,
              isNarrow: isNarrow,
            ),
          )
          .toList(),
    );
  }

  /// Bannière plein-écran d'une filière agricole — style référence
  Widget _buildDomaineSection(
    DomaineCulture domaine, {
    bool isCompact = false,
    bool isNarrow = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _ouvrirCatalogue(domaine.filiere),
        splashColor: Colors.white.withValues(alpha: 0.12),
        highlightColor: Colors.white.withValues(alpha: 0.06),
        child: Container(
          // Pleine largeur, hauteur adaptée à la taille d'écran
          width: double.infinity,
          height: isCompact ? 134 : 170,
          color: domaine.couleurFond,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. IMAGE SCÉNIQUE PLEIN FOND (couvre toute la bannière)
              Image.asset(
                domaine.image,
                fit: BoxFit.cover,
                alignment: Alignment.centerLeft,
                errorBuilder: (_, __, ___) => Container(
                  color: domaine.couleurFond,
                  child: Center(
                    child: Icon(domaine.icone, color: Colors.white24, size: 60),
                  ),
                ),
              ),

              // 2. VOILE DÉGRADÉ de gauche (transparent) vers droite (couleur thématique)
              //    Permet au texte de ressortir sur le fond coloré
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    stops: const [0.0, 0.32, 0.56, 1.0],
                    colors: [
                      domaine.couleurFond.withValues(alpha: 0.08),
                      domaine.couleurFond.withValues(alpha: 0.55),
                      domaine.couleurFond.withValues(alpha: 0.88),
                      domaine.couleurFond,
                    ],
                  ),
                ),
              ),

              // 3. VOILE DÉGRADÉ vertical bas (renforce la lisibilité)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        domaine.couleurFond.withValues(alpha: 0.65),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // 4. CONTENU TEXTUEL — centré verticalement sur la moitié droite
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isNarrow ? 16 : 24,
                  isCompact ? 10 : 16,
                  isNarrow ? 12 : 18,
                  isCompact ? 10 : 16,
                ),
                child: Row(
                  children: [
                    // Espacement : laisse la partie gauche à l'image
                    Spacer(flex: isNarrow ? 1 : 2),

                    // Colonne d'informations sur la moitié droite
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Badge Pilule "Niveau X" vert brillant
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompact ? 10 : 12,
                              vertical: isCompact ? 3 : 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1B8A3A),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  domaine.icone,
                                  size: isCompact ? 13 : 14,
                                  color: const Color(0xFF76FF03),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  domaine.niveau,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: isCompact ? 11 : 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: isCompact ? 5 : 8),

                          // Titre ligne 1 + ligne 2 (gras blanc)
                          Text(
                            domaine.titreLigne1,
                            style: GoogleFonts.poppins(
                              fontSize: isCompact ? 16 : 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1.1,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            domaine.titreLigne2,
                            style: GoogleFonts.poppins(
                              fontSize: isCompact ? 14 : 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.92),
                              height: 1.1,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),

                          SizedBox(height: isCompact ? 6 : 10),

                          // Métadonnées durée & spéculations
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_month_outlined,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  domaine.duree,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: isCompact ? 11 : 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: isNarrow ? 5 : 8),
                                child: Text(
                                  '|',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.inventory_2_outlined,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${domaine.nbCultures} spéculations',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: isCompact ? 11 : 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    SizedBox(width: isNarrow ? 8 : 12),

                    // Bouton circulaire blanc avec chevron
                    Container(
                      width: isCompact ? 38 : 44,
                      height: isCompact ? 38 : 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.22),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: const Color(0xFF0C381E),
                          size: isCompact ? 22 : 26,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 4. MENU LATÉRAL COMPLET (DRAWER) CONECTÉ AU BOUTON HAMBURGER
  // ════════════════════════════════════════════════════════════
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFFF7FAF6),
      child: Column(
        children: [
          // En-tête vert premium du menu
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF072C15), Color(0xFF134E27)],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF00E676),
                          width: 1.5,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.eco_rounded,
                          color: Color(0xFF00E676),
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AgriDigitale',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'Simulateur Agricole',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF98DFB3),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF00E676),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Niveau 1 • Apprenti Cultivateur',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            ),
          ),

          // Liste des options de navigation
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                _buildDrawerItem(
                  icon: Icons.home_rounded,
                  title: 'Accueil',
                  subtitle: 'Hub des filières agricoles',
                  estActif: true,
                  onTap: () {
                    Navigator.pop(context);
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.trending_up_rounded,
                  title: 'Mes Projets',
                  subtitle: 'Simulations & catalogue des cultures',
                  estActif: false,
                  onTap: () {
                    Navigator.pop(context);
                    _ouvrirCatalogue();
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.notifications_rounded,
                  title: 'Notifications',
                  subtitle: 'Actualités & alertes météo',
                  estActif: false,
                  aNotification: true,
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Aucune nouvelle notification pour le moment.',
                          style: GoogleFonts.poppins(fontSize: 13),
                        ),
                        backgroundColor: const Color(0xFF0C4D28),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.leaderboard_rounded,
                  title: 'Profil & Compétition',
                  subtitle: 'XP, trophées & statistiques',
                  estActif: false,
                  onTap: () {
                    Navigator.pop(context);
                    _ouvrirStatsModal();
                  },
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Divider(color: Color(0xFFD6E3D5), thickness: 1),
                ),

                _buildDrawerItem(
                  icon: Icons.arrow_back_rounded,
                  title: 'Quitter le Simulateur',
                  subtitle: 'Retourner aux actualités AgriDigitale',
                  estActif: false,
                  onTap: () {
                    Navigator.pop(context);
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),

          // Pied de menu
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Text(
              'AgriDigitale • Édition Aventure v2.1',
              style: GoogleFonts.poppins(
                color: const Color(0xFF7A9381),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Élément individuel du menu Drawer
  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool estActif,
    required VoidCallback onTap,
    bool aNotification = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: estActif ? const Color(0xFFE2F0E0) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: estActif ? const Color(0xFF0C4D28) : const Color(0xFFE8EFE7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: estActif ? Colors.white : const Color(0xFF0C381E),
                  size: 22,
                ),
              ),
            ),
            if (aNotification)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF3B30),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            color: const Color(0xFF0C381E),
            fontSize: 14.5,
            fontWeight: estActif ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.poppins(
            color: const Color(0xFF6B8772),
            fontSize: 11.5,
          ),
        ),
        trailing: estActif
            ? Container(
                width: 6,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF0C4D28),
                  borderRadius: BorderRadius.circular(3),
                ),
              )
            : const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF9DB5A4),
                size: 20,
              ),
      ),
    );
  }
}
