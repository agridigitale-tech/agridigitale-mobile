// Écran d'accueil : affiche les bannières, la recherche, les catégories,
// l'article à la une, le scroll horizontal "À ne pas manquer" (top 6 vues),
// et la liste verticale "Dernières actualités" avec pagination infinie.
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/article_service.dart';
import '../../models/article.dart';
import '../../widgets/article_card.dart';
import '../../widgets/banner_carousel.dart';
import '../../widgets/boosted_banner_overlay.dart';
import '../../widgets/categories_carousel_bar.dart';
import '../../widgets/conseil_du_jour_overlay.dart';
import '../../widgets/defi_app_bar_badge.dart';
import '../../widgets/conseil_du_jour_section.dart';
import '../../widgets/prix_produits_section.dart';
import '../../widgets/preferences_agricoles_dialog.dart';
import '../../widgets/home_skeleton_loading.dart';
import '../../widgets/revue_nouvelle_card.dart';
import '../../core/design/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/api_client.dart';
import '../../services/prix_produits_service.dart';
import '../../services/telemetry_service.dart';
import '../../widgets/bande_alerte_prix_overlay.dart';
import 'article_detail_screen.dart';
import 'search_screen.dart';
import '../main_navigation_screen.dart';
import '../favoris/favoris_screen.dart';
import 'notifications_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;

  final _service = ArticleService();
  final _apiClient = ApiClient();
  final _chronoCategorie = Stopwatch();
  late Future<List<String>> _categoriesFuture;
  String? _categorieActive;
  final List<Article> _articles = [];
  int _page = 1;
  bool _chargement = false;
  bool _chargementUne = false;
  bool _toutCharge = false;
  final _scrollController = ScrollController();
  int _notifCount = 0;
  Article? _articleUne;

  // Bannière boostée pour l'ouverture
  static bool _boosteeAfficheeSession = false;
  Map<String, dynamic>? _banniereBoostee;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chronoCategorie.start();

    _categoriesFuture = _service.listerCategories();
    _chargerCacheLocalRapide();
    _chargerDonneesAccueil();
    _chargerNotifs();
    _verifierBanniereBoostee();
    PrixProduitsService().getDerniereAlerteActive();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _verifierConseilMatin();
    });
    // Pagination infinie : charge plus d'articles quand on approche du bas
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        _chargerPlus();
      }
    });
    // Rafraîchir le badge quand une notif OneSignal arrive au premier plan.
    if (!kIsWeb) {
      try {
        OneSignal.Notifications.addForegroundWillDisplayListener((_) {
          if (mounted) _chargerNotifs();
        });
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_chronoCategorie.elapsed.inSeconds >= 3) {
      TelemetryService().trackCategorieVue(
        categorie: _categorieActive ?? 'Accueil',
        dureeSecondes: _chronoCategorie.elapsed.inSeconds,
      );
    }
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      if (_chronoCategorie.elapsed.inSeconds >= 3) {
        TelemetryService().trackCategorieVue(
          categorie: _categorieActive ?? 'Accueil',
          dureeSecondes: _chronoCategorie.elapsed.inSeconds,
        );
      }
    } else if (state == AppLifecycleState.resumed) {
      _chronoCategorie.reset();
      _chronoCategorie.start();
    }
  }

  /// Chargement instantané depuis le cache SQLite local (0ms de latence)
  Future<void> _chargerCacheLocalRapide() async {
    if (_categorieActive == 'CONSEIL DU JOUR' || _categorieActive == 'PRIX PRODUIT') return;
    try {
      final cached = await _service.recupererDepuisCacheLocal(categorie: _categorieActive);
      if (cached.isNotEmpty && _articles.isEmpty && mounted) {
        setState(() {
          _articles.addAll(cached);
        });
      }
    } catch (_) {}
  }

  /// Charge toutes les données d'accueil via la route agrégée optimisée (1 seul aller-retour réseau)
  Future<void> _chargerDonneesAccueil() async {
    if (_categorieActive != null) {
      _chargerArticleUne();
      _chargerPlus();
      return;
    }
    setState(() {
      _chargement = true;
      _chargementUne = true;
    });
    try {
      final dashboard = await _service.recupererDashboardAccueil();
      if (!mounted) return;

      setState(() {
        if (dashboard.alaUne != null) {
          _articleUne = dashboard.alaUne;
        }
        _chargementUne = false;
        if (dashboard.categories.isNotEmpty) {
          _categoriesFuture = Future.value(dashboard.categories);
        }
      });

      // Affichage progressif fluide des articles
      final nouveaux = dashboard.articles;
      final Set<String> idsExistants = _articles.map((a) => a.id).toSet();
      final aAjouter = nouveaux.where((a) => !idsExistants.contains(a.id)).toList();

      if (aAjouter.isNotEmpty) {
        if (aAjouter.length > 3) {
          setState(() {
            _articles.addAll(aAjouter.take(3));
          });
          await Future.delayed(const Duration(milliseconds: 90));
          if (!mounted) return;

          setState(() {
            _articles.addAll(aAjouter.skip(3).take(4));
          });
          await Future.delayed(const Duration(milliseconds: 80));
          if (!mounted) return;

          setState(() {
            _articles.addAll(aAjouter.skip(7));
            _page = 2;
            if (nouveaux.length < 20) _toutCharge = true;
          });
        } else {
          setState(() {
            _articles.addAll(aAjouter);
            _page = 2;
            if (nouveaux.length < 20) _toutCharge = true;
          });
        }
      } else if (nouveaux.isNotEmpty) {
        setState(() => _toutCharge = true);
      }
    } catch (e) {
      debugPrint('[HOME] Secours vers chargements individuels: $e');
      if (mounted) {
        _chargerArticleUne();
        _chargerPlus();
      }
    } finally {
      if (mounted) {
        setState(() {
          _chargement = false;
          _chargementUne = false;
        });
      }
    }
  }

  Future<void> _chargerArticleUne() async {
    if (_categorieActive != null) return;
    setState(() => _chargementUne = true);
    try {
      final article = await _service.articleUne();
      if (mounted) {
        setState(() {
          _articleUne = article;
          _chargementUne = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _chargementUne = false);
    }
  }

  Future<void> _chargerNotifs() async {
    try {
      final rep = await _apiClient.dio.get('/notifications/non-lues');
      if (mounted) setState(() => _notifCount = rep.data['count'] ?? 0);
    } catch (_) {}
  }

  /// Chargement progressif / streaming : les premiers articles s'affichent d'abord
  Future<void> _chargerPlus() async {
    if (_chargement || _toutCharge) return;
    if (_categorieActive == 'CONSEIL DU JOUR' || _categorieActive == 'PRIX PRODUIT') return;
    setState(() => _chargement = true);
    try {
      final nouveaux =
          await _service.lister(categorie: _categorieActive, page: _page);
      if (mounted) {
        final Set<String> idsExistants = _articles.map((a) => a.id).toSet();
        final aAjouter = nouveaux.where((a) => !idsExistants.contains(a.id)).toList();

        if (aAjouter.isNotEmpty) {
          if (_page == 1 && aAjouter.length > 3) {
            // Étape 1 : Les 3 premiers articles apparaissent immédiatement
            setState(() {
              _articles.addAll(aAjouter.take(3));
            });

            // Pause micro-frame pour fluidité visuelle
            await Future.delayed(const Duration(milliseconds: 90));
            if (!mounted) return;

            // Étape 2 : Les 4 suivants apparaissent
            setState(() {
              _articles.addAll(aAjouter.skip(3).take(4));
            });

            // Pause micro-frame
            await Future.delayed(const Duration(milliseconds: 80));
            if (!mounted) return;

            // Étape 3 : Le reste des articles arrive
            setState(() {
              _articles.addAll(aAjouter.skip(7));
              _page++;
              if (nouveaux.length < 20) _toutCharge = true;
            });
          } else {
            setState(() {
              _articles.addAll(aAjouter);
              _page++;
              if (nouveaux.length < 20) _toutCharge = true;
            });
          }
        } else {
          if (nouveaux.length < 20 || nouveaux.isNotEmpty) {
            setState(() => _toutCharge = true);
          }
        }
      }
    } catch (e) {
      debugPrint('[HOME] !! Erreur _chargerPlus: $e');
    }
    if (mounted) setState(() => _chargement = false);
  }

  // Filtre les articles par catégorie (null = toutes) et recharge depuis la page 1
  void _filtrer(String? cat) {
    if (_chronoCategorie.elapsed.inSeconds >= 3) {
      TelemetryService().trackCategorieVue(
        categorie: _categorieActive ?? 'Accueil',
        dureeSecondes: _chronoCategorie.elapsed.inSeconds,
      );
    }
    _chronoCategorie.reset();
    _chronoCategorie.start();

    final String? categoriePropre =
        (cat == null || cat.trim().toUpperCase() == 'HOME' || cat.trim().toUpperCase() == 'TOUT')
            ? null
            : cat.trim();

    setState(() {
      _categorieActive = categoriePropre;
      _articles.clear();
      _page = 1;
      _toutCharge = false;
      if (categoriePropre != null) _articleUne = null;
    });

    if (categoriePropre != 'CONSEIL DU JOUR' && categoriePropre != 'PRIX PRODUIT') {
      _chargerCacheLocalRapide();
      if (categoriePropre == null) _chargerArticleUne();
      _chargerPlus();
    }
  }

  Future<void> _actualiser() async {
    setState(() {
      _articles.clear();
      _page = 1;
      _toutCharge = false;
      _articleUne = null;
    });
    BannerCarousel.actualiser();
    if (_categorieActive == 'CONSEIL DU JOUR' || _categorieActive == 'PRIX PRODUIT') {
      await _chargerNotifs();
    } else if (_categorieActive == null) {
      await Future.wait([_chargerDonneesAccueil(), _chargerNotifs()]);
    } else {
      _categoriesFuture = _service.listerCategories();
      await Future.wait([_chargerArticleUne(), _chargerPlus(), _chargerNotifs()]);
    }
  }

  // Vérifie si le conseil du jour doit être affiché en superposition au matin
  Future<void> _verifierConseilMatin() async {
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    await ConseilDuJourOverlay.afficherSiNouveauMatin(context);
  }

  // Vérifie si une bannière boostée est active pour l'afficher à l'ouverture
  Future<void> _verifierBanniereBoostee() async {
    if (_boosteeAfficheeSession) return;
    try {
      final rep = await _apiClient.dio.get('/bannieres');
      final rawList = rep.data is List ? rep.data as List : [];
      final baseServer = ApiClient.baseUrl.replaceAll('/api', '');

      final boostee = rawList.firstWhere(
        (b) =>
            b != null &&
            (b['boostee'] == true || b['boostee'] == 'true') &&
            b['actif'] != false &&
            b['image'] != null &&
            (b['image'] as String).isNotEmpty,
        orElse: () => null,
      );

      if (boostee != null && mounted) {
        final img = boostee['image'] as String;
        final imageUrl = img.startsWith('http') ? img : '$baseServer$img';
        setState(() {
          _boosteeAfficheeSession = true;
          _banniereBoostee = {
            '_id': boostee['_id'],
            'image': imageUrl,
            'lien': boostee['lien'],
            'titre': boostee['titre'],
          };
        });
      }
    } catch (e) {
      debugPrint('[HomeScreen] Erreur chargement bannière boostée: $e');
    }
  }

  // Ouvre l'écran des favoris (l'onglet du bas est devenu « Revues »)
  void _allerFavoris() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const FavorisScreen()));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text('AGRIDIGITALE',
            style: TextStyle(
              color: isDark ? AppColors.vertClair : AppColors.vertFonce,
              fontWeight: FontWeight.w900,
              fontSize: 17,
              letterSpacing: 1.2,
            )),
        actions: [
          // Icône Préférences agricoles & alertes ciblées
          IconButton(
            icon: Icon(Icons.tune, color: isDark ? AppColors.vertClair : AppColors.vertPrimaire),
            tooltip: 'Mes préférences alertes',
            onPressed: () => PreferencesAgricolesDialog.afficher(context),
          ),
          // Icône favoris → ouvre l'écran des favoris
          IconButton(
            icon: Icon(Icons.bookmark_border, color: isDark ? AppColors.vertClair : AppColors.vertPrimaire),
            tooltip: 'Mes favoris',
            onPressed: _allerFavoris,
          ),
          // Défi Agricole animé ("qui fait signe" au niveau de la cloche de notification)
          const DefiAppBarBadge(),
          // Icône notification avec badge
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.notifications_none, color: isDark ? AppColors.texteSombreFort : AppColors.texteFort),
                tooltip: 'Notifications',
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsListScreen()),
                  );
                  // Rafraîchir le badge après retour
                  if (mounted) _chargerNotifs();
                },
              ),
              if (_notifCount > 0)
                Positioned(
                  top: 6,
                  right: 6,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints:
                          const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Text(
                        _notifCount > 99 ? '99+' : '$_notifCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _actualiser,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(child: BannerCarousel()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: l.t('search'),
                    prefixIcon:
                        const Icon(Icons.search, color: AppColors.grisIcone),
                  ),
                  readOnly: true,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SearchScreen())),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: FutureBuilder<List<String>>(
                future: _categoriesFuture,
                builder: (context, snap) {
                  const mainCategories = [
                    'HOME',
                    'TOGO',
                    'AFRIQUE',
                    'MONDE',
                    'CONSEIL DU JOUR',
                    'PRIX PRODUIT',
                  ];
                  final extraCats = (snap.data ?? [])
                      .map((c) => c.toUpperCase())
                      .where((c) => !mainCategories.contains(c));
                  final categories = [...mainCategories, ...extraCats];

                  return CategoriesCarouselBar(
                    categories: categories,
                    categorieActive: _categorieActive,
                    onSelectCategorie: (cat) => _filtrer(cat),
                  );
                },
              ),
            ),
              const SliverToBoxAdapter(child: Divider(height: 1)),
              if (_categorieActive == 'CONSEIL DU JOUR')
                SliverToBoxAdapter(
                  child: ConseilDuJourSection(
                    onReafficherOverlay: () => ConseilDuJourOverlay.afficher(context),
                  ),
                )
              else if (_categorieActive == 'PRIX PRODUIT')
                const SliverToBoxAdapter(
                  child: PrixProduitsSection(),
                )
              else ...[
                // 1. Article à la une (apparaît dès qu'il est prêt en premier !)
                if (_categorieActive == null) ...[
                  // Nouvelle revue pas encore vue → ouvre l'onglet Revues (index 3)
                  SliverToBoxAdapter(
                    child: RevueNouvelleCard(
                      onOuvrir: () => context
                          .findAncestorStateOfType<MainNavigationScreenState>()
                          ?.changerOnglet(3),
                    ),
                  ),
                  if (_articleUne != null)
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Colors.redAccent, Colors.orange],
                                    ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('À la une',
                                    style: GoogleFonts.inter(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3)),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '🔥 TENDANCE',
                                    style: GoogleFonts.inter(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.redAccent,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _ArticleUne(
                            article: _articleUne!,
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => ArticleDetailScreen(articleId: _articleUne!.id, articleInitial: _articleUne))),
                          ),
                        ],
                      ),
                    )
                  else if (_chargementUne)
                    SliverToBoxAdapter(
                      child: HomeSkeletonLoading.sectionUneSkeleton(context),
                    ),
                ],

                // 2. Scroll horizontal "À ne pas manquer" (Top 6 vues)
                if (_categorieActive == null) ...[
                  if (_articles.length > 1)
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0xFFE65100), Colors.amber],
                                    ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('À ne pas manquer',
                                    style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 236,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(left: 14),
                              itemBuilder: (context, i) {
                                final top = _articles.take(6).toList();
                                if (i >= top.length) return null;
                                final a = top[i];
                                return ArticleCardVerticale(
                                  article: a,
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => ArticleDetailScreen(articleId: a.id, articleInitial: a))),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_chargement && _articles.isEmpty)
                    SliverToBoxAdapter(
                      child: HomeSkeletonLoading.sectionTopVuesSkeleton(context),
                    ),
                ],

                // 3. Section "Dernières actualités" / Liste verticale progressive
                if (_articles.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 20,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [AppColors.vertPrimaire, Color(0xFF66BB6A)],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _categorieActive != null ? 'Articles : $_categorieActive' : 'Dernières actualités',
                            style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        if (i >= _articles.length) return null;
                        final a = _articles[i];
                        return ArticleCard(
                          article: a,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => ArticleDetailScreen(articleId: a.id, articleInitial: a))),
                        );
                      },
                      childCount: _articles.length,
                    ),
                  ),
                  // Shimmer sous la liste pendant le streaming des suivants
                  if (_chargement && _articles.length < 5)
                    SliverToBoxAdapter(
                      child: HomeSkeletonLoading.sectionListeSkeleton(
                        context,
                        count: 2,
                        withHeader: false,
                      ),
                    ),
                ] else if (_chargement) ...[
                  SliverToBoxAdapter(
                    child: HomeSkeletonLoading.sectionListeSkeleton(
                      context,
                      count: 3,
                      withHeader: true,
                      categorie: _categorieActive,
                    ),
                  ),
                ] else ...[
                  SliverFillRemaining(
                    child: _etatMessage(
                      Icons.article_outlined,
                      l.t('no_articles'),
                      l.t('no_articles_sub'),
                    ),
                  ),
                ],
              ],
            if (_chargement)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.vertPrimaire)),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
      if (_banniereBoostee != null)
        BoostedBannerOverlay(
          banniere: _banniereBoostee!,
          onDismissed: () {
            if (mounted) {
              setState(() => _banniereBoostee = null);
            }
          },
        ),

      // Bande jaune d'alerte en superposition (Hausse / Baisse de cours)
      ValueListenableBuilder<AlertePrixMarche?>(
        valueListenable: PrixProduitsService.alerteBandeJauneNotifier,
        builder: (context, alerte, _) {
          if (alerte == null) return const SizedBox.shrink();
          return Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: BandeAlertePrixOverlay(
                alerte: alerte,
                onFermer: () => PrixProduitsService().fermerAlerteBandeJaune(),
                onTap: () {
                  setState(() => _categorieActive = 'PRIX PRODUIT');
                  PrixProduitsService().fermerAlerteBandeJaune();
                },
              ),
            ),
          );
        },
      ),
    ],
  ),
);
}

  Widget _etatMessage(IconData icone, String titre, String sousTitre) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
        child: Column(children: [
          Icon(icone, size: 44, color: AppColors.grisIcone),
          const SizedBox(height: 10),
          Text(titre,
              style: const TextStyle(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(sousTitre,
              style:
                  TextStyle(color: Colors.grey.shade600, fontSize: 13),
              textAlign: TextAlign.center),
        ]),
      );
}

// Widget Article à la Une
class _ArticleUne extends StatelessWidget {
  final Article article;
  final VoidCallback onTap;
  const _ArticleUne({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final imageUrl = article.image;
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.vertPrimaire.withValues(alpha: 0.15),
              blurRadius: 25,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Grande image pleine largeur
              hasImage
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      height: 240,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      memCacheWidth: 900,
                      maxWidthDiskCache: 1200,
                      httpHeaders: const {'Accept': 'image/*'},
                      placeholder: (ctx, url) => Container(
                          height: 240,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFF0F4F1), Color(0xFFE8F5E9)],
                            ),
                          )),
                      errorWidget: (ctx, url, err) => Container(
                        height: 240,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFF0F4F1), Color(0xFFE8F5E9)],
                          ),
                        ),
                        child: const Icon(Icons.article,
                            size: 60, color: AppColors.vertPrimaire),
                      ),
                    )
                  : Container(
                      height: 240,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFF0F4F1), Color(0xFFE8F5E9)],
                        ),
                      ),
                      child: const Icon(Icons.article,
                          size: 60, color: AppColors.vertPrimaire),
                    ),
              // Dégradé bas
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 160,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.9),
                        Colors.black.withValues(alpha: 0.4),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ),
              // Badge "À la une"
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.redAccent, Color(0xFFFF6B6B)],
                    ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.flash_on, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('À LA UNE',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8)),
                    ],
                  ),
                ),
              ),
              // Titre en bas
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.vertPrimaire,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        article.categorie.toUpperCase(),
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    Text(
                      article.titre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.ptSerif(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.white.withValues(alpha: 0.8)),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(article.datePublication),
                          style: GoogleFonts.inter(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 11,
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
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        return 'Il y a ${diff.inMinutes} min';
      }
      return 'Il y a ${diff.inHours}h';
    } else if (diff.inDays == 1) {
      return 'Hier';
    } else if (diff.inDays < 7) {
      return 'Il y a ${diff.inDays}j';
    }
    return '${date.day}/${date.month}/${date.year}';
  }
}
