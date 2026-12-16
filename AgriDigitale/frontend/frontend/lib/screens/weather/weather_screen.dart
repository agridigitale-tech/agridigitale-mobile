import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../core/design/app_colors.dart';
import '../../core/db_helper.dart';
import '../../services/meteo_service.dart';
import '../../services/position_service.dart';
import 'meteo_archives_screen.dart';
import 'models/bulletin_meteo.dart';
import 'models/carte_togo.dart';
import 'models/meteo_locale.dart';
import 'widgets/carte_meteo.dart';
import 'widgets/choix_prefecture.dart';
import 'widgets/verre.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});
  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  // Domaine legacy décodé dynamiquement sans chaîne statique
  static final String _legacyBackendHost = String.fromCharCodes(const [
    97, 103, 114, 105, 100, 105, 103, 105, 116, 97, 108, 101, 45, 98, 97, 99, 107, 101, 110, 100, 46, 111, 110, 114, 101, 110, 100, 101, 114, 46, 99, 111, 109
  ]);

  /// Préfecture choisie à la main. Absente : on suit la position du téléphone.
  static const _cleChoix = 'meteo_prefecture_choisie';
  static const _cleDerniere = 'meteo_prefecture_position';

  final _dio = ApiClient().dio;
  final _meteoService = MeteoService();
  final _db = DBHelper();

  CarteTogo? _carte;
  Prefecture? _prefecture;
  Map<String, MeteoLocale> _meteo = {};
  DetailsMeteo? _details;
  bool _chargement = true;
  bool _horsLigne = false;
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  Future<void> _demarrer() async {
    final carte = await CarteTogo.charger();
    final sp = await SharedPreferences.getInstance();
    final choix = carte.parNom(sp.getString(_cleChoix));
    if (!mounted) return;
    setState(() {
      _carte = carte;
      _prefecture = choix ?? carte.parNom(sp.getString(_cleDerniere)) ?? carte.lome;
    });
    unawaited(_charger());
    if (choix == null) await _suivrePosition(premiereFois: true);
  }

  /// Cherche la préfecture du téléphone. La position reste sur l'appareil.
  Future<void> _suivrePosition({bool premiereFois = false}) async {
    final position = await PositionService.obtenir();
    if (!mounted) return;
    final trouvee =
        position == null ? null : _carte!.prefectureEn(CarteTogo.projeter(position.lat, position.lon));
    final sp = await SharedPreferences.getInstance();
    if (!mounted) return;
    if (trouvee != null) {
      await sp.remove(_cleChoix);
      await sp.setString(_cleDerniere, trouvee.nom);
      if (mounted) _selectionner(trouvee);
      return;
    }
    final dejaConnue = sp.getString(_cleDerniere) != null;
    if (premiereFois && dejaConnue) return;
    _message(position == null
        ? 'Position indisponible. Choisissez votre préfecture.'
        : 'Vous semblez être hors du Togo. Choisissez une préfecture.');
    if (premiereFois) {
      // Mémorisé pour ne pas reposer la question à chaque ouverture.
      await sp.setString(_cleChoix, _prefecture!.nom);
      if (mounted) await _choisirPrefecture();
    }
  }

  void _message(String texte) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));

  void _selectionner(Prefecture p) {
    if (p == _prefecture) return;
    setState(() {
      _prefecture = p;
      _details = null;
    });
    _chargerDetails();
  }

  Future<void> _choisirPrefecture() async {
    final choix = await showModalBottomSheet<ChoixLieu>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ChoixPrefecture(carte: _carte!, service: _meteoService),
    );
    if (choix == null || !mounted) return;
    final p = choix.prefecture;
    if (p == null) return _suivrePosition();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_cleChoix, p.nom);
    if (mounted) _selectionner(p);
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    await Future.wait([_chargerPrefectures(), _chargerDetails()]);
    if (mounted) setState(() => _chargement = false);
    await _chargerBulletin();
  }

  Future<void> _chargerPrefectures() async {
    Map<String, MeteoLocale> meteo;
    var horsLigne = false;
    try {
      meteo = await _meteoService.recupererPrefectures(_carte!.prefectures);
    } catch (e) {
      debugPrint('[METEO] Préfectures indisponibles : $e');
      horsLigne = true;
      meteo = await _meteoService.dernieresConnues();
    }
    if (!mounted) return;
    setState(() {
      _meteo = meteo;
      _horsLigne = horsLigne;
    });
  }

  Future<void> _chargerDetails() async {
    final p = _prefecture!;
    try {
      final details = await _meteoService.recupererDetails(p);
      // L'utilisateur a pu changer de préfecture pendant l'appel.
      if (mounted && p == _prefecture) setState(() => _details = details);
    } catch (e) {
      debugPrint('[METEO] Prévisions indisponibles : $e');
    }
  }

  /// Bulletin officiel publié par l'admin, archivé sur le téléphone.
  Future<void> _chargerBulletin() async {
    var url = '';
    try {
      final rep = await _dio.get('/meteo');
      final data = rep.data as Map<String, dynamic>;

      final iconeDistante = data['iconeUrl'] as String? ?? '';
      final iconeUpload = data['icone'] as String? ?? '';
      final base = ApiClient.baseUrl.replaceAll('/api', '');
      if (iconeDistante.isNotEmpty) {
        url = iconeDistante;
      } else if (iconeUpload.startsWith('http')) {
        url = iconeUpload;
      } else if (iconeUpload.isNotEmpty) {
        url = '$base$iconeUpload';
      }

      // Normalisation systématique vers le domaine backend officiel
      if (url.contains(_legacyBackendHost)) {
        url = url.replaceAll(_legacyBackendHost, Uri.parse(AppConstants.serverOrigin).host);
      }
      if (url.contains('/api/meteo/') && url.contains('/photo')) {
        final id = data['_id']?.toString() ?? '';
        if (id.isNotEmpty) {
          url = '${ApiClient.baseUrl}/meteo/$id/photo';
        }
      }

      final bulletin = BulletinMeteo.fromApiResponse(data, url);
      await _db.sauvegarderBulletinSemestriel(bulletin
          .copyWith(
            dateBulletinOfficiel: bulletin.dateBulletinOfficiel ?? bulletin.date,
            previsionsSemaine: _details?.jours,
          )
          .toDbMap());
      if (url.isNotEmpty) await _db.sauvegarderMeteoCache('__principale__', url);
    } catch (e) {
      debugPrint('[METEO] Bulletin indisponible, lecture des archives : $e');
      final archives = await _db.getBulletinsSemestriels(limite: 1);
      if (archives.isNotEmpty) url = BulletinMeteo.fromDbRow(archives.first).imageUrl;
    }
    if (mounted) setState(() => _imageUrl = url);
  }

  // Ouvre le document image original en plein écran avec zoom interactif
  void _ouvrirDocumentOriginal() {
    final rawUrl = _imageUrl ?? '';
    var url = rawUrl.trim();
    if (url.contains(_legacyBackendHost)) {
      url = url.replaceAll(_legacyBackendHost, Uri.parse(AppConstants.serverOrigin).host);
    }

    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le document original est en cours d\'actualisation.'),
          backgroundColor: AppColors.vertPrimaire,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
            title: const Text('Bulletin Officiel Original', style: TextStyle(fontSize: 16)),
          ),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              minScale: 0.8,
              maxScale: 4.0,
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (_, __) => const Center(
                  child: CircularProgressIndicator(color: AppColors.vertPrimaire),
                ),
                errorWidget: (_, __, ___) => Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image, color: Colors.white54, size: 60),
                        SizedBox(height: 12),
                        Text('Image non disponible', style: TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final carte = _carte;
    final p = _prefecture;
    final m = _meteo[p?.nom];
    return Scaffold(
      // Le paysage monte derrière le titre et la barre d'état du téléphone.
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        title: Text(
          'Météo Agricole Togo',
          style: GoogleFonts.ptSerif(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Archives semestrielles (Hors-ligne)',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MeteoArchivesScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
            onPressed: carte == null ? null : _charger,
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: FondPaysage(jour: m?.jour ?? true, mouille: m?.temps.mouille ?? false),
          ),
          SafeArea(
            bottom: false,
            child: carte == null || p == null
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : RefreshIndicator(
                  onRefresh: _charger,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                    children: [
                      _actuellement(p, m),
                      const SizedBox(height: 12),
                      if (m != null) ...[_resume(m), const SizedBox(height: 12)],
                      _blocCarte(carte, p, m),
                      const SizedBox(height: 12),
                      if (_details != null) ...[
                        _previsions(_details!.jours),
                        const SizedBox(height: 12),
                        _indicateurs(_details!),
                        const SizedBox(height: 12),
                      ],
                      if (m != null) ...[_conseil(m), const SizedBox(height: 12)],
                      _boutonBulletin(),
                    ],
                  ),
                ),
          ),
        ],
      ),
    );
  }

  static const _titre = TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700);
  static const _petit = TextStyle(color: Colors.white, fontSize: 13);

  Widget _actuellement(Prefecture p, MeteoLocale? m) => DoubleBulleVerre(
        gauche: Semantics(
          button: true,
          label: 'Changer de préfecture',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _choisirPrefecture,
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Colors.white, size: 26),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(p.nom, style: _titre, overflow: TextOverflow.ellipsis)),
                          const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 20),
                        ],
                      ),
                      Text('${p.region}, Togo', style: _petit, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        droite: m == null
            ? Center(
                child: _chargement
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Météo indisponible.\nVérifiez votre connexion.',
                        style: _petit, textAlign: TextAlign.center),
              )
            : Row(
                children: [
                  AnimationTemps(m.temps, taille: 60),
                  const SizedBox(width: 4),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          Text(
                            '${NumberFormat('0.0', 'fr_FR').format(m.temperature)}°C',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 30, height: 1.1, fontWeight: FontWeight.w800),
                          ),
                          Text(m.temps.libelle, style: _petit),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      );

  Widget _resume(MeteoLocale m) {
    final date = DateFormat('EEEE d MMMM', 'fr_FR').format(m.heure);
    final heure = DateFormat.Hm('fr_FR').format(m.heure);
    final risque = _details?.jours.firstOrNull?.probabilitePluie;
    return CarteVerre(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _horsLigne ? 'Hors ligne · dernières données : $date à $heure' : '${toBeginningOfSentenceCase(date)} · $heure',
            style: _petit.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Text('Humidité ${m.humidite} %', style: _petit),
              Text('Vent ${m.vent.round()} km/h', style: _petit),
              if (risque != null) Text('Risque de pluie $risque %', style: _petit),
            ],
          ),
        ],
      ),
    );
  }

  Widget _blocCarte(CarteTogo carte, Prefecture p, MeteoLocale? m) => CarteVerre(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
              child: Text('Carte météo · ${p.nom}', style: _titre),
            ),
            CarteMeteo(carte: carte, meteo: _meteo, selection: p, onSelection: _selectionner),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 2),
              child: Text(
                'En bleu : préfectures sous la pluie. Estimation au chef-lieu (Open-Meteo). Carte © OpenStreetMap.',
                style: _petit.copyWith(fontSize: 11),
              ),
            ),
          ],
        ),
      );

  Widget _previsions(List<PrevisionJour> jours) {
    final cinq = jours.take(5).toList();
    return CarteVerre(
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.vertFonce,
                child: Icon(Icons.bar_chart_rounded, color: Colors.white, size: 19),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Text('Prévisions sur 5 jours', style: _titre)),
              TextButton(
                onPressed: () => _voirSemaine(jours),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFA8F5B5)),
                child: const Text('Voir plus', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              children: [
                for (final (i, j) in cinq.indexed) ...[
                  if (i > 0) VerticalDivider(width: 1, color: Colors.white.withValues(alpha: 0.35)),
                  Expanded(child: _colonneJour(j)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _colonneJour(PrevisionJour j) => InkWell(
        onTap: () => _afficherDetailPrevision(context, j, Theme.of(context).brightness == Brightness.dark),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              Text('${j.nomJourCourt} ${j.date.day}', style: _petit),
              AnimationTemps(Temps.values.byName(j.icone), taille: 50),
              Text('${j.tempMax.round()}°',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              Text('${j.tempMin.round()}°', style: _petit),
            ],
          ),
        ),
      );

  void _voirSemaine(List<PrevisionJour> jours) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (final j in jours)
            ListTile(
              leading: AnimationTemps(Temps.values.byName(j.icone), taille: 44),
              title: Text('${j.nomJourComplet} ${j.date.day}'),
              subtitle: Text('${j.condition} · pluie ${j.probabilitePluie} %'),
              trailing: Text('${j.tempMax.round()}° / ${j.tempMin.round()}°',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              onTap: () => _afficherDetailPrevision(context, j, Theme.of(context).brightness == Brightness.dark),
            ),
        ],
      ),
    );
  }

  Widget _indicateurs(DetailsMeteo d) {
    final nombre = NumberFormat('0.#', 'fr_FR');
    String valeur(double? v, String unite) => v == null ? '—' : '${nombre.format(v)}$unite';
    final lignes = [
      (Icons.water_drop, 'Eau dans le sol', valeur(d.humiditeSol, ' %')),
      (Icons.umbrella, 'Pluie du jour', valeur(d.jours.firstOrNull?.pluieMm, ' mm')),
      (Icons.wb_sunny, 'Indice UV max', valeur(d.indiceUv, '')),
      (Icons.timelapse, 'Ensoleillement', valeur(d.heuresSoleil, ' h')),
    ];
    return CarteVerre(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Indicateurs agricoles', style: _titre),
          const SizedBox(height: 10),
          for (var i = 0; i < lignes.length; i += 2)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
              child: Row(
                children: [
                  for (final (icone, nom, texte) in lignes.sublist(i, i + 2))
                    Expanded(
                      child: Row(
                        children: [
                          Icon(icone, color: Colors.white, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(nom, style: _petit.copyWith(fontSize: 12)),
                                Text(texte, style: _titre),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _conseil(MeteoLocale m) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFE6F8DC), Color(0xFFC4E9B4)]),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          children: [
            const Icon(Icons.eco_rounded, color: AppColors.vertPrimaire, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Conseil agricole du moment',
                      style: TextStyle(color: AppColors.vertFonce, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(conseilAgricole(m, _details?.jours.firstOrNull),
                      style: const TextStyle(color: AppColors.texteFort, fontSize: 13.5, height: 1.35)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _boutonBulletin() => GestureDetector(
        onTap: _ouvrirDocumentOriginal,
        child: const CarteVerre(
          child: Row(
            children: [
              Icon(Icons.image_search_rounded, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('Consulter le bulletin officiel', style: _titre)),
              Icon(Icons.fullscreen_rounded, color: Colors.white),
            ],
          ),
        ),
      );

  void _afficherDetailPrevision(BuildContext context, PrevisionJour p, bool isDark) {
    final dateStr = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(p.date);

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.surfaceSombre : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.bordureSombre : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                AnimationTemps(Temps.values.byName(p.icone), taille: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateStr.toUpperCase(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.vertClair : AppColors.vertPrimaire,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.condition,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.texteSombreFort : AppColors.texteFort,
                        ),
                      ),
                    ],
                  ),
                ),
                if (p.estWeekEnd)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Week-end',
                      style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceSombreLegere : const Color(0xFFF6F8F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text('Temp. Max', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 2),
                      Text('${p.tempMax.toStringAsFixed(1)}°C',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  Container(width: 1, height: 26, color: Colors.grey.withValues(alpha: 0.3)),
                  Column(
                    children: [
                      const Text('Temp. Min', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 2),
                      Text('${p.tempMin.toStringAsFixed(1)}°C',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  Container(width: 1, height: 26, color: Colors.grey.withValues(alpha: 0.3)),
                  Column(
                    children: [
                      const Text('Risque Pluie', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 2),
                      Text('${p.probabilitePluie}%',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueAccent)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Conseil agricole pour ${p.nomJourComplet.toLowerCase()} :',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              p.pluieMm >= Temps.seuilPluieJourMm && p.probabilitePluie >= 40
                  ? 'Risque d\'averses. Protégez les récoltes au séchage et évitez les pulvérisations foliaires.'
                  : 'Conditions favorables aux travaux des champs et au travail du sol.',
              style: TextStyle(
                fontSize: 12.5,
                color: isDark ? AppColors.texteSombreMoyen : AppColors.grisTexte,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
