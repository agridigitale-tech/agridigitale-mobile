import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/quiz_game_models.dart';
import '../../services/quiz_game_service.dart';

/// Écran 6 (Modale) : Compétition & Statistiques
/// Comporte deux onglets :
/// - Onglet 1 : Compétition (Classement Togo/Région/Amis par XP ou Marge FCFA avec Podium Top 3)
/// - Onglet 2 : Profil Agronome (Indicateurs, Graphique Radar 4 axes, Vitrine des 4 Badges + Trophées)
class QuizCompetitionStatsModal extends StatefulWidget {
  const QuizCompetitionStatsModal({super.key});

  static Future<void> afficher(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QuizCompetitionStatsModal(),
    );
  }

  @override
  State<QuizCompetitionStatsModal> createState() => _QuizCompetitionStatsModalState();
}

class _QuizCompetitionStatsModalState extends State<QuizCompetitionStatsModal>
    with SingleTickerProviderStateMixin {
  final _service = QuizGameService();
  late TabController _tabController;

  String _filtreRegion = 'National (Togo)';
  bool _triParMarge = false; // false = tri par XP, true = tri par Marge Nette FCFA

  final List<String> _regions = [
    'National (Togo)',
    'Maritime',
    'Plateaux',
    'Centrale',
    'Kara',
    'Savanes',
    'Entre Amis',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bool isCompact = size.height < 680;
    final bool isNarrow = size.width < 365;

    return Container(
      height: size.height * (isCompact ? 0.93 : 0.90),
      decoration: const BoxDecoration(
        color: Color(0xFF1B2E1D),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 25,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Poignée drag handle
          SizedBox(height: isCompact ? 8 : 12),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          SizedBox(height: isCompact ? 8 : 12),

          // En-tête avec bouton Fermer
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isNarrow ? 16 : 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(isCompact ? 6 : 8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD54F), Color(0xFFFF8F00)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.emoji_events_rounded,
                          color: const Color(0xFF2E1C0C),
                          size: isCompact ? 20 : 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Compétition & Profil',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: isCompact ? 16 : 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Agronomes & Gestionnaires du Togo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: const Color(0xFF81C784),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          SizedBox(height: isCompact ? 8 : 12),

          // Barre d'onglets personnalisée
          Container(
            margin: EdgeInsets.symmetric(horizontal: isNarrow ? 16 : 20),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF0F1B10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(color: Color(0x3300E676), blurRadius: 8, offset: Offset(0, 2)),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: const Color(0xFFE8F5E9),
              unselectedLabelColor: Colors.white54,
              labelStyle: GoogleFonts.poppins(fontSize: isCompact ? 12 : 13, fontWeight: FontWeight.w700),
              tabs: const [
                Tab(icon: Icon(Icons.leaderboard_rounded, size: 18), text: 'Classement'),
                Tab(icon: Icon(Icons.person_pin_rounded, size: 18), text: 'Profil Agronome'),
              ],
            ),
          ),
          SizedBox(height: isCompact ? 8 : 12),

          // Contenu des onglets
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOngletClassement(isCompact: isCompact),
                _buildOngletProfil(isCompact: isCompact),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // ONGLET 1 : CLASSEMENT COMPÉTITION & PODIUM
  // ════════════════════════════════════════════════════════════
  Widget _buildOngletClassement({bool isCompact = false}) {
    return FutureBuilder<List<JoueurClassement>>(
      future: _service.getClassement(filtreRegion: _filtreRegion, triParMarge: _triParMarge),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)));
        }

        final joueurs = snapshot.data!;
        final top3 = joueurs.take(3).toList();
        final suite = joueurs.skip(3).toList();

        return Column(
          children: [
            // Barre de filtres régionaux & switch de tri
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Dropdown Région
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF243B26),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF388E3C)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _filtreRegion,
                          isExpanded: true,
                          dropdownColor: const Color(0xFF1B2E1D),
                          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF81C784)),
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          items: _regions.map((r) {
                            return DropdownMenuItem<String>(
                              value: r,
                              child: Text(r),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _filtreRegion = val);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Sélecteur de Tri : XP / Marge FCFA
                  InkWell(
                    onTap: () => setState(() => _triParMarge = !_triParMarge),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _triParMarge
                              ? [const Color(0xFFF57F17), const Color(0xFFE65100)]
                              : [const Color(0xFF2E7D32), const Color(0xFF1B5E20)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFD54F), width: 1.2),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _triParMarge ? Icons.monetization_on_rounded : Icons.star_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _triParMarge ? 'Marge FCFA' : 'XP Technique',
                            style: GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Podium Top 3 (1er, 2e, 3e)
            if (top3.isNotEmpty) _buildPodiumTop3(top3, isCompact: isCompact),
            SizedBox(height: isCompact ? 4 : 8),

            // Liste défilante des autres joueurs
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                itemCount: suite.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, i) {
                  final j = suite[i];
                  return _buildLigneJoueur(j);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPodiumTop3(List<JoueurClassement> top3, {bool isCompact = false}) {
    if (top3.isEmpty) return const SizedBox.shrink();
    final p1 = top3[0];
    final p2 = top3.length > 1 ? top3[1] : null;
    final p3 = top3.length > 2 ? top3[2] : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 2e Place (Argent)
          if (p2 != null)
            Expanded(
              child: _buildPodiumStep(
                p2,
                2,
                const Color(0xFFCFD8DC),
                const Color(0xFF90A4AE),
                isCompact ? 60 : 85,
                isCompact: isCompact,
              ),
            ),
          const SizedBox(width: 8),

          // 1ère Place (Or)
          Expanded(
            child: _buildPodiumStep(
              p1,
              1,
              const Color(0xFFFFE082),
              const Color(0xFFFFB300),
              isCompact ? 76 : 108,
              isCompact: isCompact,
            ),
          ),
          const SizedBox(width: 8),

          // 3e Place (Bronze)
          if (p3 != null)
            Expanded(
              child: _buildPodiumStep(
                p3,
                3,
                const Color(0xFFFFCCBC),
                const Color(0xFFD84315),
                isCompact ? 50 : 72,
                isCompact: isCompact,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPodiumStep(
    JoueurClassement j,
    int rang,
    Color col1,
    Color col2,
    double hauteur, {
    bool isCompact = false,
  }) {
    final double outerRadius = rang == 1 ? (isCompact ? 20 : 26) : (isCompact ? 17 : 22);
    final double innerRadius = rang == 1 ? (isCompact ? 17.5 : 23) : (isCompact ? 14.5 : 19);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Avatar avec couronne / badge
        Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: outerRadius,
              backgroundColor: col2,
              child: CircleAvatar(
                radius: innerRadius,
                backgroundColor: const Color(0xFF243B26),
                child: Text(
                  j.nom.substring(0, 1),
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: isCompact ? 13 : 16,
                  ),
                ),
              ),
            ),
            if (rang == 1)
              const Positioned(
                top: -12,
                child: Icon(Icons.workspace_premium_rounded, size: 20, color: Color(0xFFFFD700)),
              ),
          ],
        ),
        const SizedBox(height: 4),

        // Nom du joueur
        Text(
          j.nom,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            color: j.estMoi ? const Color(0xFF00E676) : Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),

        // Score (XP ou Marge)
        Text(
          _triParMarge ? '${(j.margeNetteFCFA / 1000).toStringAsFixed(0)}k F' : '${j.xp} XP',
          style: GoogleFonts.poppins(
            color: col1,
            fontWeight: FontWeight.w800,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 4),

        // Socle podium
        Container(
          height: hauteur,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [col2.withValues(alpha: 0.8), col2.withValues(alpha: 0.4)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border.all(color: col1, width: 1.5),
          ),
          child: Center(
            child: Text(
              '#$rang',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: rang == 1 ? 24 : 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLigneJoueur(JoueurClassement j) {
    final bool estMoi = j.estMoi;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: estMoi ? const Color(0x3300E676) : const Color(0xFF243B26),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: estMoi ? const Color(0xFF00E676) : const Color(0xFF2E4D30),
          width: estMoi ? 1.8 : 1.0,
        ),
      ),
      child: Row(
        children: [
          // Rang
          SizedBox(
            width: 28,
            child: Text(
              '#${j.rang}',
              style: GoogleFonts.poppins(
                color: estMoi ? const Color(0xFF00E676) : Colors.white70,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),

          // Avatar
          CircleAvatar(
            radius: 16,
            backgroundColor: estMoi ? const Color(0xFF00E676) : const Color(0xFF388E3C),
            child: Text(
              j.nom.substring(0, 1),
              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          const SizedBox(width: 10),

          // Nom et Région
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  j.nom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: estMoi ? const Color(0xFF00E676) : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                Text(
                  '${j.region} • ${j.grade}',
                  style: GoogleFonts.poppins(color: Colors.white54, fontSize: 10),
                ),
              ],
            ),
          ),

          // Valeur (XP ou Marge)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _triParMarge ? '${j.margeNetteFCFA} FCFA' : '${j.xp} XP',
                style: GoogleFonts.poppins(
                  color: _triParMarge ? const Color(0xFFFFD54F) : const Color(0xFF81C784),
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                ),
              ),
              if (_triParMarge)
                Text(
                  '${j.xp} XP',
                  style: GoogleFonts.poppins(color: Colors.white38, fontSize: 9.5),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // ONGLET 2 : PROFIL AGRONOME, RADAR 4 AXES & BADGES
  // ════════════════════════════════════════════════════════════
  Widget _buildOngletProfil({bool isCompact = false}) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _chargerProfilStats(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)));
        }

        final data = snapshot.data!;
        final GradeJoueur grade = data['grade'];
        final int xp = data['xp'];
        final Map<String, double> radar = data['radar'];

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Carte Identité Agronome
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF243B26), Color(0xFF162917)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF388E3C), width: 1.5),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: grade.couleur.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: grade.couleur, width: 2),
                      ),
                      child: Icon(grade.icone, color: grade.couleur, size: 36),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            grade.titre,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            grade.description,
                            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFFFD54F), size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '$xp XP Accumulés',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFFFFD54F),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 3 Indicateurs clés (KPIs)
              Row(
                children: [
                  _buildKpiCard('82 %', 'Réussite', Icons.check_circle_rounded, const Color(0xFF00E676)),
                  const SizedBox(width: 8),
                  _buildKpiCard('2', 'Campagnes', Icons.agriculture_rounded, const Color(0xFFFFB300)),
                  const SizedBox(width: 8),
                  _buildKpiCard('5', 'Crises Sauvées', Icons.shield_rounded, const Color(0xFF00B0FF)),
                ],
              ),
              const SizedBox(height: 22),

              // Graphique Radar : Maîtrise des 4 Filières
              Text(
                'Radar de Maîtrise des 4 Filières',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF132214),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF2E4D30)),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: isCompact ? 140 : 170,
                      child: CustomPaint(
                        painter: _RadarChartPainter(radar: radar),
                        size: Size.infinite,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: radar.entries.map((e) {
                        return Column(
                          children: [
                            Text(
                              e.key,
                              style: GoogleFonts.poppins(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '${(e.value * 100).toInt()}%',
                              style: GoogleFonts.poppins(
                                color: const Color(0xFF81C784),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Vitrine des 4 Badges de Grade
              Text(
                'Vitrine des 4 Grades d\'Agronome',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: GradeJoueur.grades.map((g) {
                  final bool estDebloque = xp >= g.xpMin;
                  return Expanded(child: _buildBadgeItem(g, estDebloque));
                }).toList(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKpiCard(String valeur, String label, IconData icon, Color col) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF243B26),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: col.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: col, size: 20),
            const SizedBox(height: 4),
            Text(
              valeur,
              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
            ),
            Text(
              label,
              style: GoogleFonts.poppins(color: Colors.white60, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgeItem(GradeJoueur g, bool estDebloque) {
    return Column(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: estDebloque ? g.couleur.withValues(alpha: 0.2) : Colors.white10,
            shape: BoxShape.circle,
            border: Border.all(
              color: estDebloque ? g.couleur : Colors.white24,
              width: estDebloque ? 2.5 : 1.2,
            ),
            boxShadow: estDebloque
                ? [BoxShadow(color: g.couleur.withValues(alpha: 0.35), blurRadius: 10)]
                : null,
          ),
          child: Icon(
            g.icone,
            color: estDebloque ? g.couleur : Colors.white24,
            size: 28,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            g.titre,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              color: estDebloque ? Colors.white : Colors.white38,
              fontSize: 9.5,
              fontWeight: estDebloque ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Future<Map<String, dynamic>> _chargerProfilStats() async {
    final grade = await _service.getGradeActuel();
    final xp = await _service.getXPTotal();
    final radar = await _service.getRadarFilieres();
    return {
      'grade': grade,
      'xp': xp,
      'radar': radar,
    };
  }
}

/// Dessinateur Canvas pour le Graphique Radar (4 Filières)
class _RadarChartPainter extends CustomPainter {
  final Map<String, double> radar;
  _RadarChartPainter({required this.radar});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.40;

    final linePaint = Paint()
      ..color = const Color(0xFF2E4D30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final fillPaint = Paint()
      ..color = const Color(0x5500E676)
      ..style = PaintingStyle.fill;

    final polygonPaint = Paint()
      ..color = const Color(0xFF00E676)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Cercles concentriques de repère
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(center, radius * (i / 3), linePaint);
    }

    final keys = radar.keys.toList();
    final int count = keys.length;
    if (count < 3) return;

    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final angle = (i * 2 * math.pi / count) - (math.pi / 2);
      final axisEnd = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawLine(center, axisEnd, linePaint);

      final val = radar[keys[i]] ?? 0.5;
      final point = Offset(
        center.dx + (radius * val) * math.cos(angle),
        center.dy + (radius * val) * math.sin(angle),
      );
      points.add(point);
    }

    // Polygone de maîtrise
    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    path.close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, polygonPaint);

    // Points sur les sommets
    final dotPaint = Paint()..color = const Color(0xFFFFD54F);
    for (final p in points) {
      canvas.drawCircle(p, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarChartPainter oldDelegate) => true;
}
