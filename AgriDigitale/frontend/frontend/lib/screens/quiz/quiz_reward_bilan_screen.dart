import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/quiz_game_models.dart';

/// Écran 5 : Écran de Récompense & Bilan de Récolte
/// Comporte DEUX MODES d'affichage selon le moment du jeu :
/// - Mode A : Fin d'une Étape intermédiaire (Étapes 1 à 7) : Plante qui grandit, XP, Santé, Rendement, Étoiles
/// - Mode B : Bilan Final de Récolte (Après Étape 8) : Ticket de caisse agricole (CA - Charges = Marge Nette FCFA), Verdict, Export PDF
class QuizRewardBilanScreen extends StatelessWidget {
  final CultureSpeculation culture;
  final int etapeNumero;
  final int scoreObtenu;
  final int totalQuestions;
  final int etoilesGagnees;
  final ProjetAgricoleState projetMaj;
  final bool estFinCampagne;

  const QuizRewardBilanScreen({
    super.key,
    required this.culture,
    required this.etapeNumero,
    required this.scoreObtenu,
    required this.totalQuestions,
    required this.etoilesGagnees,
    required this.projetMaj,
    required this.estFinCampagne,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final double usableHeight = size.height - MediaQuery.paddingOf(context).vertical;
    final bool isCompact = usableHeight < 660;
    final bool isNarrow = size.width < 365;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1E11),
      body: SafeArea(
        child: estFinCampagne
            ? _buildModeBBilanFinal(context, isCompact: isCompact, isNarrow: isNarrow)
            : _buildModeAFinEtape(context, isCompact: isCompact, isNarrow: isNarrow),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // MODE A — FIN D'ÉTAPE INTERMÉDIAIRE (Étapes 1 à 7)
  // ════════════════════════════════════════════════════════════
  Widget _buildModeAFinEtape(
    BuildContext context, {
    bool isCompact = false,
    bool isNarrow = false,
  }) {
    final bool reussie = scoreObtenu >= 6;
    final int xpGagnes = scoreObtenu * 15;
    final double avatarSize = isCompact ? 104 : 140;

    return Container(
      decoration: !reussie
          ? const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1F1110), Color(0xFF0F1E11)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            )
          : null,
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 14 : 20,
        vertical: isCompact ? 10 : 16,
      ),
      child: Column(
        children: [
          SizedBox(height: isCompact ? 4 : 10),

          // En-tête : Célébration ou Encouragement stylé
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: reussie
                  ? const Color(0xFF1B5E20).withValues(alpha: 0.45)
                  : const Color(0xFFB71C1C).withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: reussie ? const Color(0xFFFFD54F) : const Color(0xFFFF7043),
                width: 1.4,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  reussie ? Icons.check_circle_rounded : Icons.replay_circle_filled_rounded,
                  color: reussie ? const Color(0xFFFFD54F) : const Color(0xFFFF8A65),
                  size: isCompact ? 22 : 26,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    reussie ? 'ÉTAPE $etapeNumero VALIDÉE !' : 'OBJECTIF NON ATTEINT',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: reussie ? const Color(0xFFFFD54F) : const Color(0xFFFFAB91),
                      fontSize: isCompact ? 16 : 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            reussie
                ? 'Votre culture de ${culture.nom} passe au stade phénologique suivant.'
                : 'Score insuffisant ($scoreObtenu/$totalQuestions). Obtenez au moins 6/10 pour valider l\'étape.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: isCompact ? 11.5 : 12.5),
          ),
          SizedBox(height: isCompact ? 10 : 16),

          // Illustration de la plante qui grandit (défilable sur petits écrans)
          Expanded(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(isCompact ? 12 : 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: reussie
                      ? const [Color(0xFF1B2E1D), Color(0xFF132214)]
                      : const [Color(0xFF2D1917), Color(0xFF1A1211)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: reussie ? const Color(0xFF00E676) : const Color(0xFFFF7043),
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (reussie ? const Color(0xFF00E676) : const Color(0xFFFF5722))
                        .withValues(alpha: 0.20),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Image Héros ou illustration du stade
                          Container(
                            width: avatarSize,
                            height: avatarSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFFFD54F), width: 3),
                              boxShadow: const [BoxShadow(color: Color(0x44FFD54F), blurRadius: 16)],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                culture.imageHero,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.eco_rounded, size: 56, color: Color(0xFF00E676)),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: isCompact ? 10 : 14),

                          // Étoiles de maîtrise
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(3, (i) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(
                                  Icons.star_rounded,
                                  size: isCompact ? 28 : 34,
                                  color: i < etoilesGagnees ? const Color(0xFFFFD54F) : Colors.white24,
                                ),
                              );
                            }),
                          ),
                          SizedBox(height: isCompact ? 10 : 16),

                          // Résumé Chiffré : Score, XP, Santé, Rendement
                          Container(
                            padding: EdgeInsets.all(isCompact ? 10 : 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F1B10),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFF243B26)),
                            ),
                            child: Row(
                              children: [
                                Expanded(child: _buildStatMini('Score', '$scoreObtenu / $totalQuestions', const Color(0xFFFFD54F))),
                                Expanded(child: _buildStatMini('Gain XP', '+$xpGagnes XP', const Color(0xFF00E676))),
                                Expanded(child: _buildStatMini('Santé', '${projetMaj.santeCulture}%', const Color(0xFF40C4FF))),
                                Expanded(child: _buildStatMini('Rendement', '${projetMaj.rendementEstimeTha.toStringAsFixed(1)} t', const Color(0xFFFF8A80))),
                              ],
                            ),
                          ),
                          if (!reussie) ...[
                            SizedBox(height: isCompact ? 10 : 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF7043).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFFF8A65).withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.lightbulb_rounded, color: Color(0xFFFFD54F), size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Conseil : Utilisez l\'indice de l\'Agronome en bas à gauche si vous hésitez sur une question !',
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFFFFE0B2),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: isCompact ? 10 : 16),

          // Bouton Passer à l'Étape Suivante ou Réessayer
          SizedBox(
            width: double.infinity,
            height: isCompact ? 46 : 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: reussie ? const Color(0xFF2E7D32) : const Color(0xFFFF8F00),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
              ),
              onPressed: () => Navigator.pop(context),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(reussie ? Icons.arrow_forward_rounded : Icons.replay_rounded),
                  const SizedBox(width: 8),
                  Text(
                    reussie ? 'Passer à l\'Étape suivante' : 'Réessayer l\'Étape',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatMini(String label, String valeur, Color couleur) {
    return Column(
      children: [
        Text(
          valeur,
          style: GoogleFonts.poppins(color: couleur, fontWeight: FontWeight.w900, fontSize: 13),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(color: Colors.white60, fontSize: 10),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  // MODE B — BILAN FINAL DE RÉCOLTE (Ticket de Caisse Agricole)
  // ════════════════════════════════════════════════════════════
  Widget _buildModeBBilanFinal(
    BuildContext context, {
    bool isCompact = false,
    bool isNarrow = false,
  }) {
    // Calculs économiques réels
    final double rendementTha = projetMaj.rendementEstimeTha;
    // Sur une parcelle standard de 0.5 hectare (5 000 m²)
    final double surfaceHa = 0.5;
    final double productionKg = (rendementTha * 1000 * surfaceHa) * (projetMaj.santeCulture / 100.0);
    final int prixKg = culture.prixVenteMoyenKgFCFA;
    final int chiffreAffairesFCFA = (productionKg * prixKg).round();
    final int chargesFCFA = (culture.capitalDepartFCFA * 0.85).round();
    final int margeNetteFCFA = chiffreAffairesFCFA - chargesFCFA;
    final bool estRentable = margeNetteFCFA > 0;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 14 : 20,
        vertical: isCompact ? 8 : 12,
      ),
      child: Column(
        children: [
          // Titre
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.assessment_rounded, color: Color(0xFFFFD54F), size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'BILAN FINAL DE CAMPAGNE',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFFFFD54F),
                    fontSize: isCompact ? 16 : 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          Text(
            'Compte d\'exploitation réel — Culture de ${culture.nom}',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11),
          ),
          SizedBox(height: isCompact ? 8 : 12),

          // TICKET DE CAISSE AGRICOLE (défilable sur petits écrans)
          Expanded(
            child: Container(
              padding: EdgeInsets.all(isCompact ? 12 : 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF7),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 12, offset: Offset(0, 4))],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // En-tête Ticket
                            Center(
                              child: Column(
                                children: [
                                  Text(
                                    'AGRIDIGITALE EXPLOITATION',
                                    style: GoogleFonts.courierPrime(
                                      color: Colors.black87,
                                      fontSize: isCompact ? 13 : 14,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  Text(
                                    'Bordereau de Clôture de Campagne',
                                    style: GoogleFonts.courierPrime(color: Colors.black54, fontSize: 10),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    '--------------------------------------------',
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    style: TextStyle(color: Colors.black38),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Lignes Chiffrées
                            _buildLigneTicket('Production totale récoltée', '${productionKg.toStringAsFixed(0)} kg'),
                            _buildLigneTicket('Prix de vente moyen marché', '$prixKg FCFA / kg'),
                            const SizedBox(height: 4),
                            _buildLigneTicket(
                              'CHIFFRE D\'AFFAIRES BRUT',
                              '${(chiffreAffairesFCFA / 1000).toStringAsFixed(0)} 000 FCFA',
                              estGras: true,
                              couleur: const Color(0xFF2E7D32),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '--------------------------------------------',
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(color: Colors.black38),
                            ),
                            const SizedBox(height: 6),
                            _buildLigneTicket('Charges intrants & irrigation', '${((chargesFCFA * 0.6) / 1000).toStringAsFixed(0)} 000 FCFA'),
                            _buildLigneTicket('Main d\'œuvre & récolte', '${((chargesFCFA * 0.4) / 1000).toStringAsFixed(0)} 000 FCFA'),
                            _buildLigneTicket(
                              'TOTAL CHARGES CAMPAGNE',
                              '- ${(chargesFCFA / 1000).toStringAsFixed(0)} 000 FCFA',
                              estGras: true,
                              couleur: const Color(0xFFC62828),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '============================================',
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(color: Colors.black87),
                            ),
                            const SizedBox(height: 6),

                            // Résultat Marge Nette Réelle
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    'MARGE NETTE RÉELLE',
                                    style: GoogleFonts.courierPrime(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${(margeNetteFCFA / 1000).toStringAsFixed(0)} 000 FCFA',
                                  style: GoogleFonts.courierPrime(
                                    color: estRentable ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            const SizedBox(height: 10),

                            // Verdict de rentabilité
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: estRentable ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: estRentable ? const Color(0xFF43A047) : const Color(0xFFE53935)),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        estRentable ? Icons.verified_rounded : Icons.warning_rounded,
                                        size: 16,
                                        color: estRentable ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          estRentable ? 'VERDICT : PROJET TRÈS RENTABLE' : 'VERDICT : PROJET DÉFICITAIRE',
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            color: estRentable ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    estRentable
                                        ? 'Excellente gestion des arrosages et fertilisation potassique. Vous avez maximisé le calibre et vendu au bon moment.'
                                        : 'Les pertes post-récolte ou les à-coups d\'eau ont réduit le rendement commercialisable.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(color: Colors.black87, fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: isCompact ? 8 : 12),

          // Boutons : Exporter PDF & Choisir nouvelle culture
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFFD54F),
                    side: const BorderSide(color: Color(0xFFFFD54F)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Fiche projet générée et prête au partage !')),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: Text('Exporter PDF', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.check_circle_rounded, size: 18),
                  label: Text('Terminer', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLigneTicket(String libelle, String valeur, {bool estGras = false, Color? couleur}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              libelle,
              style: GoogleFonts.courierPrime(
                color: Colors.black87,
                fontSize: 11,
                fontWeight: estGras ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            valeur,
            style: GoogleFonts.courierPrime(
              color: couleur ?? Colors.black87,
              fontSize: 11.5,
              fontWeight: estGras ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
