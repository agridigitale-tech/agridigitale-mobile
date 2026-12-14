// Onglet Revues : liste des revues / magazines publiés depuis le panneau admin.
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/app_localizations.dart';
import '../../core/design/app_colors.dart';
import '../../services/revue_service.dart';
import 'revue_lecteur_screen.dart';

class RevuesScreen extends StatefulWidget {
  const RevuesScreen({super.key});
  @override
  State<RevuesScreen> createState() => _RevuesScreenState();
}

class _RevuesScreenState extends State<RevuesScreen> {
  final _service = RevueService();
  List<Revue> _revues = [];
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final liste = await _service.lister();
      if (mounted) setState(() => _revues = liste);
      RevueService().marquerVues();
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreurRevue(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  void _ouvrir(Revue revue) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RevueLecteurScreen(revue: revue)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('revues')), elevation: 0),
      body: RefreshIndicator(onRefresh: _charger, child: _contenu(l)),
    );
  }

  Widget _contenu(AppLocalizations l) {
    if (_chargement && _revues.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null && _revues.isEmpty) {
      return _messageDefilable(
        Icons.error_outline_rounded,
        _erreur!,
        action: TextButton(onPressed: _charger, child: Text(l.t('retry'))),
      );
    }
    if (_revues.isEmpty) {
      return _messageDefilable(Icons.menu_book_outlined, l.t('revues_vide'));
    }
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        childAspectRatio: 0.62,
        crossAxisSpacing: 14,
        mainAxisSpacing: 18,
      ),
      itemCount: _revues.length,
      itemBuilder: (_, i) => _CarteRevue(revue: _revues[i], onTap: () => _ouvrir(_revues[i])),
    );
  }

  // Défilable pour que le tirer-pour-actualiser fonctionne aussi sur les états vides
  Widget _messageDefilable(IconData icone, String texte, {Widget? action}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(icone, size: 56, color: AppColors.grisIcone),
        const SizedBox(height: 12),
        Text(texte, textAlign: TextAlign.center),
        if (action != null) Center(child: action),
      ],
    );
  }
}

class _CarteRevue extends StatelessWidget {
  final Revue revue;
  final VoidCallback onTap;
  const _CarteRevue({required this.revue, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fond = isDark ? AppColors.surfaceSombre : const Color(0xFFEFF5EC);
    final placeholder = Container(
      color: fond,
      alignment: Alignment.center,
      child: Icon(
        revue.estPdf ? Icons.picture_as_pdf_outlined : Icons.menu_book_outlined,
        size: 48,
        color: AppColors.vertPrimaire,
      ),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Material(
              elevation: 3,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: SizedBox.expand(
                child: revue.couverture == null
                    ? placeholder
                    : CachedNetworkImage(
                        imageUrl: revue.couverture!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => placeholder,
                        errorWidget: (_, __, ___) => placeholder,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            revue.titre,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          if (revue.description.isNotEmpty)
            Text(
              revue.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
            ),
        ],
      ),
    );
  }
}
