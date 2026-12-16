// Recherche d'articles : historique, suggestions pendant la saisie, puis résultats.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/article_service.dart';
import '../../models/article.dart';
import '../../widgets/article_card.dart';
import '../../core/design/app_colors.dart';
import '../../core/suggestions_recherche.dart';
import 'article_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _cleHistorique = 'recherche_articles_historique';
  static const _maxHistorique = 15;

  final _service = ArticleService();
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  List<String> _historique = [];
  List<Article>? _resultats; // null = pas encore cherché, [] = aucun résultat
  bool _chargement = false;
  bool _erreur = false;
  bool _suggerer = true; // masquées une fois la recherche validée

  @override
  void initState() {
    super.initState();
    _chargerHistorique();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _chargerHistorique() async {
    final sp = await SharedPreferences.getInstance();
    if (mounted) setState(() => _historique = sp.getStringList(_cleHistorique) ?? []);
  }

  Future<void> _enregistrerHistorique(List<String> liste) async {
    setState(() => _historique = liste);
    final sp = await SharedPreferences.getInstance();
    await sp.setStringList(_cleHistorique, liste);
  }

  void _memoriser(String texte) {
    final t = texte.trim();
    if (t.length < 2) return;
    _enregistrerHistorique(
      [t, ..._historique.where((h) => sansAccents(h) != sansAccents(t))].take(_maxHistorique).toList(),
    );
  }

  void _surChangement(String texte) {
    _debounce?.cancel();
    setState(() {
      _suggerer = true;
      if (texte.trim().length < 2) {
        _resultats = null;
        _chargement = false;
        _erreur = false;
      }
    });
    _debounce = Timer(const Duration(milliseconds: 350), () => _rechercher(texte));
  }

  /// Recherche validée : clavier, historique ou suggestion.
  void _lancer(String texte) {
    final t = texte.trim();
    if (t.length < 2) return;
    _debounce?.cancel();
    _ecrire(t);
    _focus.unfocus();
    setState(() => _suggerer = false);
    _memoriser(t);
    _rechercher(t);
  }

  /// Copie la suggestion dans le champ pour la compléter, sans la lancer.
  void _reprendre(String texte) {
    _ecrire('$texte ');
    _focus.requestFocus();
    _surChangement(_controller.text);
  }

  void _ecrire(String texte) => _controller.value =
      TextEditingValue(text: texte, selection: TextSelection.collapsed(offset: texte.length));

  Future<void> _rechercher(String texte) async {
    final motCle = texte.trim();
    if (motCle.length < 2) return;
    setState(() {
      _chargement = true;
      _erreur = false;
    });
    List<Article>? resultats;
    try {
      resultats = await _service.rechercher(motCle);
    } catch (_) {}
    // Une réponse lente ne doit pas remplacer celle d'une saisie plus récente.
    if (!mounted || _controller.text.trim() != motCle) return;
    setState(() {
      _resultats = resultats;
      _erreur = resultats == null;
      _chargement = false;
    });
  }

  void _ouvrir(Article article) {
    _memoriser(_controller.text);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ArticleDetailScreen(articleId: article.id, articleInitial: article),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          focusNode: _focus,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _surChangement,
          onSubmitted: _lancer,
          decoration: const InputDecoration(hintText: 'Rechercher un article...', border: InputBorder.none),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Effacer',
              onPressed: () {
                _controller.clear();
                _surChangement('');
                _focus.requestFocus();
              },
            ),
        ],
        bottom: _chargement
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2, color: AppColors.vertPrimaire),
              )
            : null,
      ),
      body: _controller.text.trim().length < 2 ? _vueHistorique() : _vueResultats(),
    );
  }

  Widget _vueHistorique() {
    if (_historique.isEmpty) {
      return const Center(child: Text('Tapez au moins 2 caractères pour lancer la recherche'));
    }
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              const Expanded(
                child: Text('Recherches récentes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              TextButton(onPressed: () => _enregistrerHistorique([]), child: const Text('Tout effacer')),
            ],
          ),
        ),
        for (final h in _historique) _ligne(h, recente: true),
      ],
    );
  }

  Widget _ligne(String texte, {required bool recente}) => ListTile(
        dense: true,
        leading: Icon(recente ? Icons.history : Icons.search, color: AppColors.grisIcone),
        title: Text(texte, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
        onTap: () => _lancer(texte),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (recente)
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                tooltip: 'Supprimer de l\'historique',
                onPressed: () => _enregistrerHistorique(_historique.where((h) => h != texte).toList()),
              ),
            IconButton(
              icon: const Icon(Icons.north_west, size: 18),
              tooltip: 'Reprendre cette recherche',
              onPressed: () => _reprendre(texte),
            ),
          ],
        ),
      );

  Widget _vueResultats() {
    final q = sansAccents(_controller.text.trim());
    final resultats = _resultats ?? const <Article>[];
    final recentes = _suggerer
        ? _historique.where((h) => sansAccents(h).startsWith(q) && sansAccents(h) != q).take(3).toList()
        : const <String>[];
    final dejaVues = recentes.map(sansAccents).toSet();
    final suggestions = [
      for (final h in recentes) _ligne(h, recente: true),
      if (_suggerer)
        for (final s in completer(q, resultats.map((a) => a.titre)))
          if (!dejaVues.contains(sansAccents(s))) _ligne(s, recente: false),
    ];

    final message = _erreur
        ? 'Recherche impossible. Vérifiez votre connexion.'
        : (_resultats != null && resultats.isEmpty && !_chargement ? 'Aucun résultat pour cette recherche' : null);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverList.list(children: [
          ...suggestions,
          if (suggestions.isNotEmpty) const Divider(height: 1),
          if (message != null)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Text(message, textAlign: TextAlign.center),
                  if (_erreur)
                    TextButton(
                      onPressed: () => _rechercher(_controller.text),
                      child: const Text('Réessayer'),
                    ),
                ],
              ),
            ),
        ]),
        SliverList.builder(
          itemCount: resultats.length,
          itemBuilder: (context, i) => ArticleCard(article: resultats[i], onTap: () => _ouvrir(resultats[i])),
        ),
      ],
    );
  }
}
