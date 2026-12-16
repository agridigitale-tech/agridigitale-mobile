import 'package:flutter/material.dart';
import '../../../core/design/app_colors.dart';
import '../../../services/meteo_service.dart';
import '../models/carte_togo.dart';

/// Réponse de la feuille de choix. Sans préfecture : suivre la position du téléphone.
class ChoixLieu {
  final Prefecture? prefecture;
  const ChoixLieu(this.prefecture);
}

class ChoixPrefecture extends StatefulWidget {
  final CarteTogo carte;
  final MeteoService service;

  const ChoixPrefecture({super.key, required this.carte, required this.service});

  @override
  State<ChoixPrefecture> createState() => _ChoixPrefectureState();
}

class _ChoixPrefectureState extends State<ChoixPrefecture> {
  String _recherche = '';
  String? _erreur;
  bool _enCours = false;

  static String _simple(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[éèê]'), 'e')
      .replaceAll(RegExp('[ôö]'), 'o')
      .replaceAll('à', 'a');

  /// Un village absent de la liste est situé sur la carte pour trouver sa préfecture.
  Future<void> _chercherLocalite(String nom) async {
    if (nom.trim().length < 2 || _enCours) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    String erreur;
    try {
      final lieu = await widget.service.chercherLocalite(nom.trim());
      final p = lieu == null ? null : widget.carte.prefectureEn(CarteTogo.projeter(lieu.lat, lieu.lon));
      if (p != null) {
        if (mounted) Navigator.pop(context, ChoixLieu(p));
        return;
      }
      erreur = 'Localité introuvable au Togo';
    } catch (_) {
      erreur = 'Recherche impossible : vérifiez votre connexion';
    }
    if (mounted) {
      setState(() {
        _enCours = false;
        _erreur = erreur;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _simple(_recherche.trim());
    final liste = widget.carte.prefectures
        .where((p) => _simple('${p.nom} ${p.chefLieu} ${p.region}').contains(q))
        .toList()
      ..sort((a, b) => _simple(a.nom).compareTo(_simple(b.nom)));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: TextField(
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Préfecture, ville ou village',
                  prefixIcon: const Icon(Icons.search),
                  errorText: _erreur,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() {
                  _recherche = v;
                  _erreur = null;
                }),
                onSubmitted: (v) =>
                    liste.length == 1 ? Navigator.pop(context, ChoixLieu(liste.single)) : _chercherLocalite(v),
              ),
            ),
            if (_enCours) const LinearProgressIndicator(),
            Expanded(
              child: ListView(
                children: [
                  ListTile(
                    leading: const Icon(Icons.my_location, color: AppColors.vertPrimaire),
                    title: const Text('Utiliser ma position'),
                    subtitle: const Text('Approximative, elle reste sur votre téléphone'),
                    onTap: () => Navigator.pop(context, const ChoixLieu(null)),
                  ),
                  const Divider(height: 1),
                  for (final p in liste)
                    ListTile(
                      title: Text(p.nom),
                      subtitle: Text('${p.chefLieu} · Région ${p.region}'),
                      onTap: () => Navigator.pop(context, ChoixLieu(p)),
                    ),
                  if (liste.isEmpty)
                    ListTile(
                      leading: const Icon(Icons.travel_explore),
                      title: Text('Chercher « ${_recherche.trim()} » au Togo'),
                      onTap: () => _chercherLocalite(_recherche),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
