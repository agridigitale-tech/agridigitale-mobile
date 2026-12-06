import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/quiz_game_models.dart';
import '../../services/quiz_game_service.dart';
import 'quiz_gameplay_screen.dart';

/// Details metadata for each of the 8 steps along the agricultural roadmap
class _EtapeDetail {
  final int numero;
  final String titre;
  final String description;
  final String duree;
  final String taches;
  final String imagePath;

  const _EtapeDetail({
    required this.numero,
    required this.titre,
    required this.description,
    required this.duree,
    required this.taches,
    required this.imagePath,
  });
}

/// Écran 3 : La Roadmap des 8 Étapes (Carte 3D d'Aventure Verticale 3x Écran)
/// - Défilement vertical de la carte (Étape 1 en bas -> Étape 8 au sommet)
/// - Arrière-plan 3D panoramique haute définition (5 400 px)
/// - Animation 3D de la plaque en bois tombant du haut retenue par ses cordes
/// - Animation 3D de la tomate flottante et oscillante dans le badge supérieur
/// - Jalons en pierre avec pin glossy vert (actif) ou pierre grise avec cadenas (verrouillé)
/// - Cartes étapes ivoire avec photos d'actions réelles au champ
/// - Bouton d'action vert brillant en bas
class QuizRoadmapScreen extends StatefulWidget {
  final CultureSpeculation culture;

  const QuizRoadmapScreen({
    super.key,
    required this.culture,
  });

  @override
  State<QuizRoadmapScreen> createState() => _QuizRoadmapScreenState();
}

class _QuizRoadmapScreenState extends State<QuizRoadmapScreen>
    with TickerProviderStateMixin {
  final _service = QuizGameService();
  final ScrollController _scrollController = ScrollController();
  bool _positionInitialisee = false;

  // Coordonnées dans le repère de l'image 1080×7560, mises à l'échelle
  // selon la largeur logique de l'écran.
  static const double _largeurImageCarte = 1080.0;
  static const double _hauteurImageCarte = 7560.0;

  // Animation de la plaque en bois suspendue par les cordes
  late AnimationController _plaqueDropController;
  late Animation<double> _plaqueDropAnimation;
  late Animation<double> _plaqueSwayAnimation;
  late Animation<double> _plaqueTiltAnimation;

  // Animation de pulsation du pin actif
  late AnimationController _pinPulseController;
  late Animation<double> _pinPulseAnimation;
  late Animation<double> _pinGlowAnimation;

  // Données des 8 étapes pour la tomate (et filière maraîchage)
  late final List<_EtapeDetail> _etapesDetails;

  @override
  void initState() {
    super.initState();

    _initialiserEtapesDetails();
    _initialiserAnimations();
  }

  bool get _estSpeculationDebloquee => widget.culture.id == 'tomate';

  void _initialiserEtapesDetails() {
    if (widget.culture.id == 'tomate') {
      _etapesDetails = [
        const _EtapeDetail(
          numero: 1,
          titre: 'Préparation du sol',
          description: 'Préparez un sol meuble, fertile et parfaitement drainé.',
          duree: '1 à 3 jours',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/roadmap_etape_1.webp',
        ),
        const _EtapeDetail(
          numero: 2,
          titre: 'Semis et pépinière',
          description: 'Semez vos graines certifiées dans un substrat sain.',
          duree: '5 à 7 jours',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/etape semis et pépiniere.png',
        ),
        const _EtapeDetail(
          numero: 3,
          titre: 'Repiquage',
          description: 'Transplantez les jeunes plants vigoureux au champ.',
          duree: '2 à 4 jours',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/roadmap_etape_3.webp',
        ),
        const _EtapeDetail(
          numero: 4,
          titre: 'Entretien & Tuteurage',
          description: 'Arrosez, désherbez et fixez les tuteurs en bambou.',
          duree: 'Tout au long du cycle',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/roadmap_etape_4.webp',
        ),
        const _EtapeDetail(
          numero: 5,
          titre: 'Floraison et nouaison',
          description: 'Surveillez l’apparition des fleurs et des jeunes fruits.',
          duree: '10 à 15 jours',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/roadmap_etape_5.webp',
        ),
        const _EtapeDetail(
          numero: 6,
          titre: 'Protection des plants',
          description: 'Détectez le mildiou et la chenille Tuta absoluta.',
          duree: 'Surveillance continue',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/roadmap_etape_6.webp',
        ),
        const _EtapeDetail(
          numero: 7,
          titre: 'Récolte des tomates',
          description: 'Cueillez les fruits mûrs sans meurtrissure.',
          duree: '2 à 3 semaines',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/etape recole.png',
        ),
        const _EtapeDetail(
          numero: 8,
          titre: 'Vente & Bilan financier',
          description: 'Commercialisez au marché et calculez votre marge brute.',
          duree: '3 à 5 jours',
          taches: '1 tâche',
          imagePath: 'assets/images/designquizz/roadmap_etape_8.webp',
        ),
      ];
      return;
    }

    final String id = widget.culture.id;
    String img(int step) => 'assets/images/designquizz/roadmap/$id/etape_$step.webp';

    final Map<String, List<List<String>>> specsParCulture = {
      'piment': [
        ['Préparation du sol', 'Préparez des planches riches et bien drainées.', '1 à 3 jours'],
        ['Semis et pépinière', 'Semez vos graines en alvéoles sous ombrière.', '5 à 7 jours'],
        ['Repiquage', 'Transplantez les jeunes plants sur sol paillé.', '2 à 4 jours'],
        ['Entretien & Paillage', 'Arrosez régulièrement et maintenez le paillage.', 'Tout au long du cycle'],
        ['Floraison et nouaison', 'Favorisez la nouaison des fleurs et jeunes fruits.', '10 à 15 jours'],
        ['Protection des plants', 'Prévenez les pucerons, acariens et maladies.', 'Surveillance continue'],
        ['Récolte des piments', 'Récoltez les piments bien colorés sans abîmer.', '2 à 4 semaines'],
        ['Vente & Bilan financier', 'Conditionnez et vendez votre récolte au marché.', '3 à 5 jours'],
      ],
      'oignon': [
        ['Préparation du sol', 'Ameublissez et nivelez finement les planches.', '2 à 3 jours'],
        ['Semis et pépinière', 'Semez en pépinière dense sur substrat sain.', '6 à 8 jours'],
        ['Repiquage', 'Repiquez les plantules en lignes espacées.', '3 à 5 jours'],
        ['Entretien & Sarclage', 'Désherbez et irriguez sans excès d\'eau.', 'Tout au long du cycle'],
        ['Bulbaison', 'Accompagnez le grossissement des bulbes.', '15 à 20 jours'],
        ['Protection des plants', 'Surveillez les thrips et le mildiou.', 'Surveillance continue'],
        ['Récolte et séchage', 'Arrachez et faites sécher les bulbes à l\'ombre.', '1 à 2 semaines'],
        ['Vente & Conservation', 'Triez en filets et commercialisez au bon prix.', '3 à 5 jours'],
      ],
      'concombre': [
        ['Préparation du sol', 'Formez des billons enrichis en compost mûr.', '1 à 2 jours'],
        ['Semis direct', 'Semez directement en poquets sur sol humide.', '3 à 5 jours'],
        ['Levée et éclaircissage', 'Conservez les plants les plus vigoureux.', '4 à 6 jours'],
        ['Palissage et entretien', 'Installez les tuteurs et guidez les lianes.', 'Tout au long du cycle'],
        ['Floraison et pollinisation', 'Préservez les pollinisateurs pendant la floraison.', '8 à 12 jours'],
        ['Protection des plants', 'Luttez contre l\'oïdium et les mouches des fruits.', 'Surveillance continue'],
        ['Récolte des concombres', 'Cueillez les fruits fermes tous les 2 jours.', '2 à 3 semaines'],
        ['Vente & Bilan financier', 'Emballez proprement et calculez votre marge.', '2 à 4 jours'],
      ],
      'gombo': [
        ['Préparation du sol', 'Labourez et incorporez la fumure organique.', '1 à 3 jours'],
        ['Semis en poquets', 'Semez 2 à 3 graines par poquet espacé.', '4 à 6 jours'],
        ['Levée et démariage', 'Ne gardez qu\'un plant robuste par poquet.', '5 à 7 jours'],
        ['Entretien et buttage', 'Sarclez et buttez les pieds pour les stabiliser.', 'Tout au long du cycle'],
        ['Floraison', 'Suivez l\'ouverture des fleurs et jeunes gousses.', '10 à 14 jours'],
        ['Protection des plants', 'Protégez contre les chenilles et jassides.', 'Surveillance continue'],
        ['Récolte des gombos', 'Récoltez les gousses tendres avant durcissement.', '3 à 4 semaines'],
        ['Vente & Bilan financier', 'Vendez frais au marché et évaluez le profit.', '2 à 4 jours'],
      ],
      'mais_hybride': [
        ['Préparation du sol', 'Labourez en profondeur avant les premières pluies.', '2 à 4 jours'],
        ['Semis en ligne', 'Semez le long du cordeau à densité optimale.', '2 à 3 jours'],
        ['Levée et démariage', 'Démaries à 2 plants par poquet après levée.', '7 à 10 jours'],
        ['Sarclage et fertilisation', 'Désherbez et apportez l\'engrais de couverture.', 'Tout au long du cycle'],
        ['Floraison et épiaison', 'Assurez une bonne humidité à l\'épiaison.', '12 à 18 jours'],
        ['Protection contre chenilles', 'Surveillez la chenille légionnaire d\'automne.', 'Surveillance continue'],
        ['Récolte des épis', 'Récoltez les épis bien secs à maturité.', '1 à 2 semaines'],
        ['Égrenage et vente', 'Séchez, égrenez et stockez en sacs propres.', '3 à 5 jours'],
      ],
      'riz_irrigue': [
        ['Aménagement des casiers', 'Nivelez les casiers et vérifiez les diguettes.', '3 à 5 jours'],
        ['Pépinière de riz', 'Préparez une pépinière dense et bien arrosée.', '15 à 21 jours'],
        ['Repiquage en ligne', 'Repiquez les brins vigoureux sous lame d\'eau.', '3 à 5 jours'],
        ['Gestion de l\'eau', 'Maîtrisez le niveau d\'eau et la fertilisation.', 'Tout au long du cycle'],
        ['Montaison et épiaison', 'Suivez la sortie des panicules en plein soleil.', '15 à 20 jours'],
        ['Protection des cultures', 'Protégez contre les foreurs et oiseaux.', 'Surveillance continue'],
        ['Récolte du paddy', 'Moissonnez quand 85 % des grains sont dorés.', '1 à 2 semaines'],
        ['Battage et vente', 'Battez, vannez et commercialisez votre riz.', '3 à 5 jours'],
      ],
      'soja': [
        ['Préparation du sol', 'Préparez un lit de semences plat et meuble.', '2 à 3 jours'],
        ['Semis et inoculation', 'Semez en lignes serrées avec semences saines.', '2 à 4 jours'],
        ['Levée uniforme', 'Vérifiez la densité de levée sur la parcelle.', '5 à 7 jours'],
        ['Entretien et sarclage', 'Maintenez la parcelle propre sans mauvaises herbes.', 'Tout au long du cycle'],
        ['Floraison et gousses', 'Observez la floraison et le remplissage des gousses.', '15 à 20 jours'],
        ['Protection des cultures', 'Surveillez les punaises et maladies foliaires.', 'Surveillance continue'],
        ['Récolte à maturité', 'Récoltez avant l\'éclatement des gousses sèches.', '1 semaine'],
        ['Battage et vente', 'Triez les graines propres et vendez en gros.', '3 à 5 jours'],
      ],
      'manioc': [
        ['Préparation des billons', 'Confectionnez de gros billons bien aérés.', '3 à 5 jours'],
        ['Préparation des boutures', 'Sélectionnez des tiges saines de 20 à 25 cm.', '1 à 2 jours'],
        ['Plantation des boutures', 'Plantez les boutures inclinées à 45 degrés.', '2 à 4 jours'],
        ['Entretien et sarclage', 'Sarclez régulièrement les 3 premiers mois.', '3 mois'],
        ['Développement des tubercules', 'Laissez la canopée couvrir et nourrir les racines.', '4 à 6 mois'],
        ['Protection phytosanitaire', 'Détectez la mosaïque et les cochenilles.', 'Surveillance continue'],
        ['Récolte des tubercules', 'Déterrez les tubercules mûrs sans les casser.', '2 à 3 semaines'],
        ['Transformation et vente', 'Transformez en gari/cossettes ou vendez frais.', '1 semaine'],
      ],
      'banane_plantain': [
        ['Choix et trouaison', 'Creusez des trous enrichis en matière organique.', '3 à 5 jours'],
        ['Préparation des rejets', 'Parementer et assainir les rejets ou PIF.', '2 à 3 jours'],
        ['Mise en terre', 'Plantez les rejets en zone humide bien drainée.', '2 à 4 jours'],
        ['Paillage et entretien', 'Paillez largement et œilletonnez les rejets.', 'Tout au long du cycle'],
        ['Floraison et régime', 'Suivez la sortie de la fleur et du régime.', '2 à 3 mois'],
        ['Haubanage et protection', 'Tuteurez les pieds lourds contre le vent.', 'Surveillance continue'],
        ['Récolte des régimes', 'Coupez les régimes pleins à maturité verte.', '3 à 4 semaines'],
        ['Vente au marché', 'Commercialisez les régimes triés au marché.', '3 à 5 jours'],
      ],
      'gingembre': [
        ['Préparation du sol', 'Dressez des planches légères riches en humus.', '2 à 4 jours'],
        ['Préparation des rhizomes', 'Sélectionnez des éclats de rhizomes germés.', '2 à 3 jours'],
        ['Plantation et paillage', 'Plantez et couvrez immédiatement de paillis.', '2 à 4 jours'],
        ['Entretien et ombrage', 'Maintenez l\'humidité et un léger ombrage.', 'Tout au long du cycle'],
        ['Grossissement des rhizomes', 'Buttez légèrement la base des tiges.', '2 à 3 mois'],
        ['Protection des plants', 'Prévenez la pourriture des rhizomes.', 'Surveillance continue'],
        ['Récolte du gingembre', 'Déterrez les touffes mûres avec soin.', '2 semaines'],
        ['Séchage et vente', 'Lavez, séchez et vendez à forte valeur ajoutée.', '1 semaine'],
      ],
      'curcuma': [
        ['Préparation du sol', 'Aménagez des planches drainantes riches en compost.', '2 à 4 jours'],
        ['Préparation des semenceaux', 'Choisissez des rhizomes mères sains et fermes.', '2 à 3 jours'],
        ['Plantation en billons', 'Mettez en terre sous paillis protecteur.', '2 à 4 jours'],
        ['Entretien et arrosage', 'Arrosez régulièrement sans engorger le sol.', 'Tout au long du cycle'],
        ['Floraison et maturation', 'Observez la floraison puis le jaunissement.', '2 à 3 mois'],
        ['Protection des cultures', 'Surveillez les maladies fongiques du feuillage.', 'Surveillance continue'],
        ['Récolte du curcuma', 'Récoltez les rhizomes orangés à pleine maturité.', '2 semaines'],
        ['Transformation et vente', 'Séchez, moulez en poudre ou vendez frais.', '1 semaine'],
      ],
      'coton': [
        ['Préparation du sol', 'Labourez et billonnez dès les premières pluies.', '3 à 5 jours'],
        ['Semis en ligne', 'Semez en lignes droites avec semences traitées.', '2 à 4 jours'],
        ['Levée et démariage', 'Démaries à 2 plants par poquet à 15 jours.', '1 semaine'],
        ['Sarclage et buttage', 'Maintenez les rangs propres et bien buttés.', 'Tout au long du cycle'],
        ['Floraison et capsules', 'Suivez la formation des fleurs et capsules vertes.', '3 à 4 semaines'],
        ['Protection phytosanitaire', 'Protégez les capsules contre les chenilles.', 'Surveillance continue'],
        ['Récolte de l\'or blanc', 'Cueillez le coton graine bien sec et propre.', '3 à 4 semaines'],
        ['Classement et vente', 'Livrez à la coopérative pour pesée et paiement.', '1 semaine'],
      ],
      'palmier_huile': [
        ['Préparation du terrain', 'Défrichez et piquetez en triangle à 9 m.', '1 à 2 semaines'],
        ['Pré-pépinière', 'Élevez les graines germées sous ombrière.', '3 à 4 mois'],
        ['Pépinière principale', 'Transférez en grands sachets polyéthylène.', '6 à 8 mois'],
        ['Plantation au champ', 'Plantez les plants Tenera avec plante de couverture.', '1 à 2 semaines'],
        ['Entretien du rond', 'Désherbez le rond autour de chaque jeune palmier.', 'Continu'],
        ['Protection et taille', 'Élaguez les palmes sèches et protégez le cœur.', 'Surveillance continue'],
        ['Récolte des régimes', 'Coupez les régimes mûrs rouge-orangé.', 'Continu'],
        ['Extraction et vente', 'Vendez les régimes ou extrayez l\'huile rouge.', 'Continu'],
      ],
    };

    final rows = specsParCulture[id] ??
        List.generate(
          8,
          (i) => [
            EtapeRoadmap.titresOfficiels[i],
            'Maîtrisez cette étape clé pour réussir votre culture de ${widget.culture.nom}.',
            '3 à 7 jours',
          ],
        );

    _etapesDetails = List.generate(8, (i) {
      final step = i + 1;
      return _EtapeDetail(
        numero: step,
        titre: rows[i][0],
        description: rows[i][1],
        duree: rows[i][2],
        taches: '1 tâche',
        imagePath: img(step),
      );
    });
  }

  void _initialiserAnimations() {
    // 1. Animation physique de chute et balancement 3D de la plaque en bois
    _plaqueDropController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    // Chute avec rebond élastique
    _plaqueDropAnimation = Tween<double>(begin: -320.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _plaqueDropController,
        curve: const Interval(0.0, 0.70, curve: Curves.bounceOut),
      ),
    );

    // Balancement pendulaire amorti sur l'axe Z (gauche - droite)
    _plaqueSwayAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.0, end: 0.16), weight: 20),
      TweenSequenceItem(tween: Tween<double>(begin: 0.16, end: -0.12), weight: 25),
      TweenSequenceItem(tween: Tween<double>(begin: -0.12, end: 0.07), weight: 25),
      TweenSequenceItem(tween: Tween<double>(begin: 0.07, end: -0.03), weight: 15),
      TweenSequenceItem(tween: Tween<double>(begin: -0.03, end: 0.0), weight: 15),
    ]).animate(
      CurvedAnimation(
        parent: _plaqueDropController,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutQuad),
      ),
    );

    // Inclinaison 3D sur l'axe X (bascule avant - arrière)
    _plaqueTiltAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.40, end: -0.15), weight: 35),
      TweenSequenceItem(tween: Tween<double>(begin: -0.15, end: 0.08), weight: 30),
      TweenSequenceItem(tween: Tween<double>(begin: 0.08, end: 0.0), weight: 35),
    ]).animate(
      CurvedAnimation(
        parent: _plaqueDropController,
        curve: const Interval(0.20, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _plaqueDropController.forward();

    // 2. Pulsation du pin actif
    _pinPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);

    _pinPulseAnimation = Tween<double>(begin: 0.96, end: 1.06).animate(
      CurvedAnimation(parent: _pinPulseController, curve: Curves.easeInOutBack),
    );

    _pinGlowAnimation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _pinPulseController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _plaqueDropController.dispose();
    _pinPulseController.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════
  // COORDONNÉES DES ÉTAPES DU BAS VERS LE HAUT
  // ════════════════════════════════════════════════════════════
  // Étape 1 est en bas (Y ~ 6450) et Étape 8 est en haut (Y ~ 820)
  // Alignées sur le sentier de terre réel de roadmap_background_tall.webp (1080×7560)
  static double _calculerYPourEtape(int etape) {
    switch (etape) {
      case 1:
        return 6450.0; // Étape 1 : Préparation du sol (en bas)
      case 2:
        return 5760.0; // Étape 2 : Semis et pépinière
      case 3:
        return 4920.0; // Étape 3 : Repiquage
      case 4:
        return 4080.0; // Étape 4 : Entretien & Tuteurage
      case 5:
        return 3200.0; // Étape 5 : Floraison & Nouaison
      case 6:
        return 2280.0; // Étape 6 : Protection phytosanitaire
      case 7:
        return 1520.0; // Étape 7 : Récolte
      case 8:
        return 820.0;  // Étape 8 : Vente & Bilan au sommet
      default:
        return 6450.0;
    }
  }

  /// Position horizontale (0.0 à 1.0) du centre du sentier sur l'image de fond
  static double _calculerXRatioPourEtape(int etape) {
    switch (etape) {
      case 1:
        return 0.72; // Route en bas à droite -> Pin à droite, carte à gauche
      case 2:
        return 0.76; // Virage à droite -> Pin à droite, carte à gauche
      case 3:
        return 0.42; // Route vers les serres -> Pin à gauche, carte à droite
      case 4:
        return 0.68; // Route montant à droite -> Pin à droite, carte à gauche
      case 5:
        return 0.24; // Route à gauche -> Pin à gauche, carte à droite
      case 6:
        return 0.64; // Route à droite -> Pin à droite, carte à gauche
      case 7:
        return 0.66; // Route vers le moulin -> Pin à droite, carte à gauche
      case 8:
        return 0.34; // Sommet vers la grange -> Pin à gauche, carte à droite
      default:
        return 0.50;
    }
  }

  // True = Pin à gauche du sentier, Carte à droite ; False = Carte à gauche, Pin à droite
  static bool _estPinAGauche(int etape) {
    return _calculerXRatioPourEtape(etape) < 0.50;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProjetAgricoleState>(
      future: _service.getProjet(widget.culture),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Color(0xFF0F1E11),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF00E676)),
            ),
          );
        }

        final projet = snapshot.data!;

        return Scaffold(
          backgroundColor: const Color(0xFF0D1B0F),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final double largeurEcran = constraints.maxWidth;
              final double hauteurEcran = constraints.maxHeight;
              final bool isCompact = hauteurEcran < 680;
              final bool isNarrow = largeurEcran < 365;
              final double echelleCarte = largeurEcran / _largeurImageCarte;
              final double hauteurCarte = _hauteurImageCarte * echelleCarte;
              if (!_positionInitialisee) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _scrollController.hasClients && !_positionInitialisee) {
                    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
                    _positionInitialisee = true;
                  }
                });
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  // ── 1. CARTE DÉFILABLE VERTICALEMENT ──
                  SingleChildScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      height: hauteurCarte,
                      width: largeurEcran,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // A. Image de fond panoramique haute définition (1080×7560 px)
                          Image.asset(
                            'assets/images/designquizz/roadmap_background_tall.webp',
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, __, ___) => Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Color(0xFF1A3A1A), Color(0xFF2E7D32), Color(0xFF1B5E20)],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ),

                          // B. Léger voile subtil pour la lisibilité des cartes
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.12),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.22),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),

                          // C. En-tête Plaque en bois tout en haut de la carte (non figé)
                          Positioned(
                            top: MediaQuery.paddingOf(context).top,
                            left: isNarrow ? 12 : 16,
                            right: isNarrow ? 12 : 16,
                            child: _buildPlaqueBoisSuspendue(
                              isCompact: isCompact,
                              isNarrow: isNarrow,
                            ),
                          ),

                          // D. Message de verrouillage en haut si la spéculation n'est pas encore débloquée
                          if (!_estSpeculationDebloquee)
                            Positioned(
                              top: 470 * echelleCarte,
                              left: 20,
                              right: 20,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xEE102E17),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: const Color(0xFFFFD54F), width: 1.6),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.35),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.lock_clock_rounded, color: Color(0xFFFFD54F), size: 24),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Terminez d\'abord les étapes de la spéculation précédente (Tomate) pour débloquer ${widget.culture.nom}.',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // E. Alerte Mission Crise (intercalée entre étape 5 et 6, près du pont)
                          if (_estSpeculationDebloquee)
                            Positioned(
                              top: 2680 * echelleCarte,
                              left: 20,
                              right: 20,
                              child: _buildNoeudMissionCrise(projet),
                            ),

                          // F. Les 8 Étapes du bas vers le haut alignées sur le sentier
                          ..._buildToutesLesEtapes(
                            projet,
                            largeurEcran,
                            echelleCarte,
                            isNarrow: isNarrow,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── 2. BOUTON RETOUR FLOTTANT EN HAUT À GAUCHE ──
                  Positioned(
                    top: 0,
                    left: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isNarrow ? 12 : 16,
                          vertical: isCompact ? 4 : 8,
                        ),
                        child: _buildBoutonRetour(),
                      ),
                    ),
                  ),

                  // ── 3. BOUTON ACTION INFÉRIEUR : COMMENCER LA ROADMAP ──
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: _buildBandeauActionInferieur(projet, isCompact: isCompact),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════
  // 1. BOUTON RETOUR CIRCULAIRE BLANC
  // ════════════════════════════════════════════════════════════
  Widget _buildBoutonRetour() {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Center(
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF1E281F),
            size: 20,
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 2. PLAQUE EN BOIS SUSPENDUE + AGRONOME (EN-TÊTE EN HAUT DE CARTE)
  // ════════════════════════════════════════════════════════════
  Widget _buildPlaqueBoisSuspendue({bool isCompact = false, bool isNarrow = false}) {
    final double plaqueWidth = isCompact ? 175 : (isNarrow ? 200 : 230);
    return AnimatedBuilder(
      animation: _plaqueDropController,
      builder: (context, child) {
        final double dropY = _plaqueDropAnimation.value;
        final double swayZ = _plaqueSwayAnimation.value;
        final double tiltX = _plaqueTiltAnimation.value;

        return Transform(
          alignment: Alignment.topCenter,
          transform: Matrix4.translationValues(0.0, dropY, 0.0)
            ..setEntry(3, 2, 0.0014)
            ..rotateX(tiltX)
            ..rotateZ(swayZ),
          child: child,
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
                    // Image de la plaque recadrée sans marge transparente inférieure
                    ClipRect(
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: 0.78,
                        child: SizedBox(
                          width: plaqueWidth,
                          child: Image.asset(
                            'assets/images/designquizz/roadmap_plaque_detouree.png',
                            width: plaqueWidth,
                            fit: BoxFit.contain,
                            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                              if (frame == null && !wasSynchronouslyLoaded) return child;
                              return Stack(
                                alignment: Alignment.center,
                                children: [
                                  child,
                                  Positioned(
                                    left: plaqueWidth * 0.12,
                                    right: plaqueWidth * 0.12,
                                    top: plaqueWidth * 0.34,
                                    child: Text(
                                      'Roadmap de la spéculation',
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: isCompact ? 12.5 : (isNarrow ? 14 : 15.5),
                                        height: 1.05,
                                        fontWeight: FontWeight.w900,
                                        shadows: const [
                                          Shadow(color: Colors.black87, blurRadius: 5, offset: Offset(0, 2)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: plaqueWidth * 0.20,
                                    right: plaqueWidth * 0.20,
                                    top: plaqueWidth * 0.625,
                                    child: Text(
                                      widget.culture.nom,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFFF4FFE8),
                                        fontSize: isCompact ? 12 : (isNarrow ? 13.5 : 15),
                                        height: 1,
                                        fontWeight: FontWeight.w900,
                                        shadows: const [
                                          Shadow(color: Colors.black87, blurRadius: 5, offset: Offset(0, 2)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                            errorBuilder: (_, __, ___) => Container(
                              width: plaqueWidth,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8D5325),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFD7A868), width: 2.5),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Roadmap de la spéculation',
                                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2E7D32),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      widget.culture.nom,
                                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Sous-titre guidage sur le ciel clair
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: SizedBox(
                        width: plaqueWidth + 10,
                        child: Text(
                          'Suivez les étapes clés pour réussir votre projet agricole.',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF143D18),
                            fontSize: isCompact ? 10.5 : 11.5,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            shadows: const [
                              Shadow(color: Colors.white70, blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 5. TOUTES LES ÉTAPES DU BAS VERS LE HAUT (1 À 8)
  // ════════════════════════════════════════════════════════════
  List<Widget> _buildToutesLesEtapes(
    ProjetAgricoleState projet,
    double largeurEcran,
    double echelleCarte, {
    bool isNarrow = false,
  }) {
    final widgets = <Widget>[];
    final double pinWidth = isNarrow ? 54.0 : 62.0;

    for (int num = 1; num <= 8; num++) {
      final double y = _calculerYPourEtape(num) * echelleCarte;
      final double xRatio = _calculerXRatioPourEtape(num);
      final bool pinAGauche = _estPinAGauche(num);
      final detail = _etapesDetails[num - 1];

      final double rawPinCenterX = xRatio * largeurEcran;
      final double pinCenterX = pinAGauche
          ? rawPinCenterX.clamp(pinWidth / 2 + 8, largeurEcran * 0.38)
          : rawPinCenterX.clamp(largeurEcran * 0.62, largeurEcran - pinWidth / 2 - 8);

      final double pinLeft = pinCenterX - (pinWidth / 2);
      final double carteLeft = pinAGauche ? (pinCenterX + pinWidth / 2 + 6) : 10.0;
      final double carteRight = pinAGauche ? 10.0 : (largeurEcran - pinCenterX + pinWidth / 2 + 6);

      final int etapeActuelle = projet.etapeActuelle;
      final bool estTermine = _estSpeculationDebloquee &&
          (num < etapeActuelle || (num == 8 && projet.estTermine));
      final bool estActif =
          _estSpeculationDebloquee && (num == etapeActuelle) && !projet.estTermine;
      final bool estVerrouille = !_estSpeculationDebloquee || num > etapeActuelle;

      // Carte étape positionnée à côté du jalon
      widgets.add(
        Positioned(
          top: estActif ? y - 16 : y,
          left: carteLeft,
          right: carteRight,
          child: InkWell(
            onTap: estVerrouille
                ? () {
                    if (!_estSpeculationDebloquee) {
                      _afficherMessageSpeculationBloquee();
                    }
                  }
                : () => _lancerEtape(num),
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (estActif)
                  Padding(
                    padding: const EdgeInsets.only(left: 6, bottom: 4),
                    child: AnimatedBuilder(
                      animation: _pinPulseController,
                      builder: (context, child) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00C853),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00E676).withValues(alpha: _pinGlowAnimation.value * 0.65),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: child,
                        );
                      },
                      child: Text(
                        'Étape active',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                _buildCarteEtapeIvoire(
                  detail: detail,
                  projet: projet,
                  estActif: estActif,
                  estTermine: estTermine,
                  estVerrouille: estVerrouille,
                  isNarrow: isNarrow,
                ),
              ],
            ),
          ),
        ),
      );

      // Pin jalon posé directement sur le sentier
      widgets.add(
        Positioned(
          top: y + 4,
          left: pinLeft,
          child: GestureDetector(
            onTap: estVerrouille ? null : () => _lancerEtape(num),
            child: _buildPinMilestone(
              numero: num,
              estActif: estActif,
              estTermine: estTermine,
              estVerrouille: estVerrouille,
              isNarrow: isNarrow,
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  // ════════════════════════════════════════════════════════════
  // 6. PIN JALON 3D VECTORIEL AVEC SOCLE EN PIERRE
  // ════════════════════════════════════════════════════════════
  Widget _buildPinMilestone({
    required int numero,
    required bool estActif,
    required bool estTermine,
    required bool estVerrouille,
    bool isNarrow = false,
  }) {
    final double pinWidth = isNarrow ? 54 : 62;
    final double pinHeight = isNarrow ? 70 : 80;

    Widget buildPinBody(double glow) {
      return SizedBox(
        width: pinWidth,
        height: pinHeight,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            CustomPaint(
              size: Size(pinWidth, pinHeight),
              painter: _PinJalonPainter(
                estActif: estActif,
                estTermine: estTermine,
                glowIntensity: glow,
              ),
            ),
            Positioned(
              top: isNarrow ? 9 : 11,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    numero.toString().padLeft(2, '0'),
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: isNarrow ? 15 : 17,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      shadows: const [
                        Shadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 1)),
                      ],
                    ),
                  ),
                  if (estVerrouille)
                    const Icon(
                      Icons.lock_rounded,
                      color: Colors.white,
                      size: 12,
                    )
                  else if (estTermine)
                    const Icon(
                      Icons.check_rounded,
                      color: Color(0xFFFFD54F),
                      size: 13,
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (estActif) {
      return AnimatedBuilder(
        animation: _pinPulseController,
        builder: (context, child) {
          return Transform.scale(
            scale: _pinPulseAnimation.value,
            child: buildPinBody(_pinGlowAnimation.value),
          );
        },
      );
    }

    return buildPinBody(0.0);
  }

  // ════════════════════════════════════════════════════════════
  // 7. CARTE ÉTAPE IVOIRE AVEC PHOTO PLEINE HAUTEUR À DROITE
  // ════════════════════════════════════════════════════════════
  Widget _buildCarteEtapeIvoire({
    required _EtapeDetail detail,
    required ProjetAgricoleState projet,
    required bool estActif,
    required bool estTermine,
    required bool estVerrouille,
    bool isNarrow = false,
  }) {
    final int score = projet.scoresParEtape[detail.numero] ?? 0;
    final int etoiles = projet.etoilesParEtape[detail.numero] ?? 0;
    final double photoWidth = isNarrow ? 76 : 92;

    final Color borderColor = estActif
        ? const Color(0xFFAEEA00)
        : estTermine
            ? const Color(0xFF81C784)
            : const Color(0xFFE2D38B);

    Widget buildCard(double glow) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: borderColor,
            width: estActif ? 2.4 : 1.8,
          ),
          boxShadow: [
            if (estActif)
              BoxShadow(
                color: const Color(0xFFAEEA00).withValues(alpha: 0.28 + glow * 0.35),
                blurRadius: 18 + glow * 8,
                spreadRadius: 1 + glow * 1.5,
              ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFCF8E6), Color(0xFFF3ECD0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Textes descriptifs à gauche
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isNarrow ? 10 : 12,
                        8,
                        isNarrow ? 6 : 8,
                        8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            detail.titre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF144219),
                              fontSize: isNarrow ? 12 : 13,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            detail.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF2C3A2F),
                              fontSize: isNarrow ? 9.5 : 10,
                              fontWeight: FontWeight.w500,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  detail.duree,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF1B5E20),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '|',
                                style: GoogleFonts.poppins(color: Colors.black26, fontSize: 10),
                              ),
                              const SizedBox(width: 5),
                              const Icon(Icons.bar_chart_rounded, size: 13, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 3),
                              Text(
                                estTermine ? '$score/10' : detail.taches,
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF1B5E20),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (estTermine) ...[
                                const SizedBox(width: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    3,
                                    (i) => Icon(
                                      Icons.star_rounded,
                                      size: 11,
                                      color: i < etoiles ? const Color(0xFFFFB300) : Colors.black12,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Photo pleine hauteur à droite avec découpe courbe + contour doré/vert
                  SizedBox(
                    width: photoWidth,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipPath(
                          clipper: _SlantedPhotoClipper(),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                detail.imagePath,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.asset(
                                  widget.culture.imageHero,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              if (estVerrouille)
                                Container(
                                  color: Colors.black.withValues(alpha: 0.25),
                                ),
                              if (estTermine)
                                Container(
                                  color: const Color(0xFF00C853).withValues(alpha: 0.22),
                                  alignment: Alignment.topRight,
                                  padding: const EdgeInsets.all(5),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF00C853),
                                    ),
                                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 12),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        CustomPaint(
                          painter: _SlantedPhotoBorderPainter(
                            borderColor: borderColor,
                            strokeWidth: estActif ? 2.6 : 2.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (estActif) {
      return AnimatedBuilder(
        animation: _pinPulseController,
        builder: (context, _) => buildCard(_pinGlowAnimation.value),
      );
    }
    return buildCard(0.0);
  }

  // ════════════════════════════════════════════════════════════
  // 8. NŒUD ALERTE MISSION CRISE
  // ════════════════════════════════════════════════════════════
  Widget _buildNoeudMissionCrise(ProjetAgricoleState projet) {
    return AnimatedBuilder(
      animation: _pinGlowAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: 0.96 + (_pinGlowAnimation.value * 0.06),
          child: child,
        );
      },
      child: InkWell(
        onTap: () => _lancerMissionCrise(),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF1744), Color(0xFFB71C1C)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF1744).withValues(alpha: 0.65),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ALERTE : MISSION CRISE !',
                      style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                    Text(
                      'Ravageur Tuta Absoluta détecté sur les feuilles',
                      style: GoogleFonts.poppins(color: Colors.white70, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'INTERVENIR',
                  style: GoogleFonts.poppins(color: const Color(0xFFB71C1C), fontSize: 10, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 9. BANDEAU ACTION INFÉRIEUR : COMMENCER LA ROADMAP
  // ════════════════════════════════════════════════════════════
  Widget _buildBandeauActionInferieur(ProjetAgricoleState projet, {bool isCompact = false}) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, isCompact ? 6 : 10, 16, isCompact ? 10 : 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.70),
            Colors.black.withValues(alpha: 0.95),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: isCompact ? 46 : 54,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _estSpeculationDebloquee
                  ? const Color(0xFF00C853)
                  : const Color(0xFF455A64),
              foregroundColor: Colors.white,
              elevation: 8,
              shadowColor: (_estSpeculationDebloquee
                      ? const Color(0xFF00E676)
                      : Colors.black)
                  .withValues(alpha: 0.7),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            ),
            onPressed: () {
              HapticFeedback.heavyImpact();
              if (!_estSpeculationDebloquee) {
                _afficherMessageSpeculationBloquee();
                return;
              }
              _lancerEtape(projet.etapeActuelle);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_estSpeculationDebloquee) ...[
                  const Icon(Icons.lock_rounded, size: 18, color: Color(0xFFFFD54F)),
                  const SizedBox(width: 8),
                ],
                Text(
                  !_estSpeculationDebloquee
                      ? 'Spéculation verrouillée'
                      : (projet.etapeActuelle == 1
                          ? 'Commencer la roadmap'
                          : 'Continuer l\'étape ${projet.etapeActuelle}'),
                  style: GoogleFonts.poppins(
                    fontSize: isCompact ? 14.5 : 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _afficherMessageSpeculationBloquee() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0F381E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFB300).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_rounded, color: Color(0xFFFFD54F), size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${widget.culture.nom} verrouillée',
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Text(
          'Terminez d\'abord les étapes de la spéculation précédente (Tomate) pour débloquer la campagne ${widget.culture.nom}.',
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13, height: 1.45),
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

  Future<void> _lancerEtape(int numero) async {
    HapticFeedback.mediumImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizGameplayScreen(
          culture: widget.culture,
          etapeNumero: numero,
          estMissionCrise: false,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _lancerMissionCrise() async {
    HapticFeedback.heavyImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizGameplayScreen(
          culture: widget.culture,
          etapeNumero: 5,
          estMissionCrise: true,
        ),
      ),
    );
    if (mounted) setState(() {});
  }
}

/// Peintre vectoriel 3D pour le jalon (socle en pierre + goutte glossy verte ou grise)
class _PinJalonPainter extends CustomPainter {
  final bool estActif;
  final bool estTermine;
  final double glowIntensity;

  const _PinJalonPainter({
    required this.estActif,
    required this.estTermine,
    this.glowIntensity = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;

    // 1. Socle en pierre ovale 3D en bas du pin
    final Rect baseShadowRect = Rect.fromCenter(
      center: Offset(cx, size.height - 6),
      width: size.width * 0.86,
      height: 14,
    );
    canvas.drawOval(
      baseShadowRect.shift(const Offset(0, 3)),
      Paint()..color = Colors.black.withValues(alpha: 0.38),
    );
    canvas.drawOval(
      baseShadowRect.shift(const Offset(0, 2)),
      Paint()..color = const Color(0xFF6E716E),
    );
    canvas.drawOval(
      baseShadowRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFD5D8D3), Color(0xFF9EA39E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(baseShadowRect),
    );

    // 2. Halo lumineux si étape active
    final double r = size.width * 0.40;
    final Offset headCenter = Offset(cx, r + 4);
    final Offset tipPoint = Offset(cx, size.height - 8);

    if (estActif) {
      // Halo radial doré/vert éclatant derrière le pin actif
      final double auraRadius = r * (2.1 + glowIntensity * 0.45);
      canvas.drawCircle(
        headCenter,
        auraRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFF59D).withValues(alpha: 0.72 + glowIntensity * 0.22),
              const Color(0xFFAEEA00).withValues(alpha: 0.45 + glowIntensity * 0.20),
              const Color(0xFF00E676).withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(Rect.fromCircle(center: headCenter, radius: auraRadius)),
      );

      // Rayons de brillance subtils autour du jalon actif
      final Paint rayPaint = Paint()
        ..color = const Color(0xFFFFF9C4).withValues(alpha: 0.35 + glowIntensity * 0.25)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 8; i++) {
        final double angle = (i * math.pi / 4);
        final Offset pStart = headCenter + Offset(math.cos(angle), math.sin(angle)) * (r * 1.15);
        final Offset pEnd = headCenter + Offset(math.cos(angle), math.sin(angle)) * (r * (1.75 + glowIntensity * 0.35));
        canvas.drawLine(pStart, pEnd, rayPaint);
      }
    }

    // 3. Corps du pin en forme de goutte inversée
    final Path pinPath = Path();
    pinPath.moveTo(tipPoint.dx, tipPoint.dy);
    pinPath.cubicTo(
      cx - r * 0.35,
      size.height - 20,
      cx - r * 1.05,
      headCenter.dy + r * 0.55,
      cx - r,
      headCenter.dy,
    );
    pinPath.arcToPoint(
      Offset(cx + r, headCenter.dy),
      radius: Radius.circular(r),
      clockwise: true,
    );
    pinPath.cubicTo(
      cx + r * 1.05,
      headCenter.dy + r * 0.55,
      cx + r * 0.35,
      size.height - 20,
      tipPoint.dx,
      tipPoint.dy,
    );
    pinPath.close();

    // Ombre du pin
    canvas.drawPath(
      pinPath.shift(const Offset(0, 2.5)),
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );

    // Dégradé glossy selon l'état
    final List<Color> gradColors = estActif
        ? const [Color(0xFF8CE600), Color(0xFF1DB954), Color(0xFF0E7C32)]
        : estTermine
            ? const [Color(0xFF66BB6A), Color(0xFF2E7D32), Color(0xFF1B5E20)]
            : const [Color(0xFFCFD4D0), Color(0xFF9EA4A0), Color(0xFF6F7571)];

    final Rect pinBounds = Rect.fromLTWH(cx - r, 4, r * 2, size.height - 12);
    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = LinearGradient(
          colors: gradColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(pinBounds),
    );

    // Bordure blanche / claire subtile
    canvas.drawPath(
      pinPath,
      Paint()
        ..color = Colors.white.withValues(alpha: estActif ? 0.85 : 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Reflet glossy en haut du pin
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - r * 0.25, headCenter.dy - r * 0.48),
        width: r * 0.75,
        height: r * 0.32,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.32),
    );
  }

  @override
  bool shouldRepaint(covariant _PinJalonPainter oldDelegate) {
    return oldDelegate.estActif != estActif ||
        oldDelegate.estTermine != estTermine ||
        oldDelegate.glowIntensity != glowIntensity;
  }
}

/// Découpe le bord gauche de la photo avec une courbe douce inclinée
/// identique aux cartes de la maquette de référence.
class _SlantedPhotoClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();
    path.moveTo(16, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(2, size.height);
    path.quadraticBezierTo(0, size.height * 0.45, 16, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Dessine le contour doré/vert le long du bord gauche courbe de la photo
class _SlantedPhotoBorderPainter extends CustomPainter {
  final Color borderColor;
  final double strokeWidth;

  const _SlantedPhotoBorderPainter({
    required this.borderColor,
    this.strokeWidth = 2.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Path borderPath = Path()
      ..moveTo(16, 0)
      ..quadraticBezierTo(0, size.height * 0.45, 2, size.height);

    canvas.drawPath(
      borderPath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SlantedPhotoBorderPainter oldDelegate) {
    return oldDelegate.borderColor != borderColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
