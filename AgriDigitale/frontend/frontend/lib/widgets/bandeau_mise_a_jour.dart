// Bandeau « Nouvelle version disponible » au-dessus de la barre d'onglets.
// Google Play détecte, télécharge et installe ; le code natif est dans MainActivity.kt.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_localizations.dart';
import '../core/design/app_colors.dart';

class BandeauMiseAJour extends StatefulWidget {
  const BandeauMiseAJour({super.key});

  @override
  State<BandeauMiseAJour> createState() => _BandeauMiseAJourState();
}

class _BandeauMiseAJourState extends State<BandeauMiseAJour> {
  static const _canal = MethodChannel('agridigitale/mise_a_jour');
  static const _cleRappel = 'maj_rappel_apres';
  static const _delaiRappel = Duration(days: 3);

  late final AppLifecycleListener _cycleDeVie;
  String? _etat; // null (caché), disponible, telechargement, telechargee
  int _recus = 0;
  int _total = 0;
  bool _occupe = false;

  @override
  void initState() {
    super.initState();
    _canal.setMethodCallHandler((appel) async {
      if (appel.method == 'etat') _appliquer(appel.arguments as Map);
    });
    _cycleDeVie = AppLifecycleListener(onResume: _verifier);
    _verifier();
  }

  @override
  void dispose() {
    _canal.setMethodCallHandler(null);
    _cycleDeVie.dispose();
    super.dispose();
  }

  Future<void> _verifier() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rappel = prefs.getInt(_cleRappel) ?? 0;
      if (DateTime.now().millisecondsSinceEpoch < rappel) return;
      final infos = await _canal.invokeMapMethod<String, dynamic>('verifier');
      // Un téléchargement a pu démarrer pendant la vérification : ne pas l'écraser.
      if (infos == null || (_etat == 'telechargement' && infos['etat'] == 'disponible')) return;
      _appliquer(infos);
    } on PlatformException catch (e) {
      debugPrint('[MiseAJour] Vérification impossible : $e');
    } on MissingPluginException {
      // iOS : pas de mise à jour dans l'app.
    }
  }

  void _appliquer(Map infos) {
    if (!mounted) return;
    final echec = infos['etat'] == 'echec';
    setState(() {
      _etat = echec ? 'disponible' : infos['etat'] as String;
      _recus = infos['recus'] as int;
      // Google Play renvoie parfois 0 en fin de téléchargement : garder la taille connue.
      final total = infos['total'] as int;
      if (total > 0) _total = total;
    });
    if (echec) _signalerEchec();
  }

  void _signalerEchec() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).t('maj_echec'))),
    );
  }

  Future<void> _lancer(String action) async {
    setState(() => _occupe = true);
    try {
      await _canal.invokeMethod(action);
    } on PlatformException catch (e) {
      debugPrint('[MiseAJour] $action : $e');
      _signalerEchec();
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _plusTard() async {
    setState(() => _etat = null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        _cleRappel, DateTime.now().add(_delaiRappel).millisecondsSinceEpoch);
  }

  String _mo(int octets) =>
      '${(octets / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Mo';

  @override
  Widget build(BuildContext context) {
    if (_etat == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vert = isDark ? AppColors.vertClair : AppColors.vertPrimaire;
    final enCours = _etat == 'telechargement';
    final prete = _etat == 'telechargee';

    final titre = l.t(enCours
        ? 'maj_telechargement'
        : prete
            ? 'maj_prete'
            : 'maj_disponible');
    final taille = _total == 0 || prete
        ? ''
        : enCours
            ? '${_mo(_recus)} / ${_mo(_total)}'
            : _mo(_total);

    return Container(
      width: double.infinity,
      color: vert.withValues(alpha: 0.12),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.system_update, color: vert, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(titre,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
              ),
              Text(taille, style: const TextStyle(fontSize: 13)),
            ],
          ),
          if (enCours)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 6),
              child: LinearProgressIndicator(
                value: _total == 0 || _recus == 0 ? null : _recus / _total,
                color: vert,
                backgroundColor: vert.withValues(alpha: 0.2),
                minHeight: 4,
              ),
            )
          else
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _occupe ? null : _plusTard,
                  child: Text(l.t('maj_plus_tard')),
                ),
                FilledButton(
                  onPressed: _occupe
                      ? null
                      : () => _lancer(prete ? 'installer' : 'telecharger'),
                  style: FilledButton.styleFrom(
                    backgroundColor: vert,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                  ),
                  child: Text(l.t(prete ? 'maj_redemarrer' : 'maj_telecharger')),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
