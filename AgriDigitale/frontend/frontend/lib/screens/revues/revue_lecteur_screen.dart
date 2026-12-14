// Lecteur d'une revue, à l'intérieur de l'app.
// Lien (FlipHTML5…) : vraie page web dans une WebView, animations de page comprises.
// PDF : téléchargé une fois, gardé sur le téléphone, lu avec zoom.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:pdfx/pdfx.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_localizations.dart';
import '../../core/design/app_colors.dart';
import '../../services/revue_service.dart';

class RevueLecteurScreen extends StatefulWidget {
  final Revue revue;
  const RevueLecteurScreen({super.key, required this.revue});
  @override
  State<RevueLecteurScreen> createState() => _RevueLecteurScreenState();
}

class _RevueLecteurScreenState extends State<RevueLecteurScreen> {
  bool _pleinEcran = false;

  @override
  void dispose() {
    // Toujours rendre les barres système en quittant le lecteur
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _basculerPleinEcran() {
    setState(() => _pleinEcran = !_pleinEcran);
    SystemChrome.setEnabledSystemUIMode(
      _pleinEcran ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lecteur = widget.revue.estPdf
        ? _LecteurPdf(revue: widget.revue)
        : _LecteurWeb(url: widget.revue.lien ?? '');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _pleinEcran
          ? null
          : AppBar(
              title: Text(widget.revue.titre, maxLines: 1, overflow: TextOverflow.ellipsis),
              actions: [
                IconButton(
                  icon: const Icon(Icons.fullscreen),
                  tooltip: AppLocalizations.of(context).t('revue_plein_ecran'),
                  onPressed: _basculerPleinEcran,
                ),
              ],
            ),
      body: Stack(
        children: [
          Positioned.fill(child: _pleinEcran ? lecteur : SafeArea(top: false, child: lecteur)),
          if (_pleinEcran)
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
                    onPressed: _basculerPleinEcran,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Lien web (FlipHTML5) ──
class _LecteurWeb extends StatefulWidget {
  final String url;
  const _LecteurWeb({required this.url});
  @override
  State<_LecteurWeb> createState() => _LecteurWebState();
}

class _LecteurWebState extends State<_LecteurWeb> {
  double _progression = 0;
  bool _erreur = false;

  // Réglages pour que le feuilletage animé tourne comme dans un navigateur
  final _reglages = InAppWebViewSettings(
    javaScriptEnabled: true,
    domStorageEnabled: true,
    mediaPlaybackRequiresUserGesture: false,
    allowsInlineMediaPlayback: true,
    hardwareAcceleration: true,
    useHybridComposition: true,
    useWideViewPort: true,
    loadWithOverviewMode: true,
    supportZoom: true,
    builtInZoomControls: true,
    displayZoomControls: false,
    disallowOverScroll: true,
    cacheMode: CacheMode.LOAD_DEFAULT, // le téléphone garde les pages déjà vues
    useShouldOverrideUrlLoading: true,
    transparentBackground: true,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_erreur) {
      return _Erreur(
        texte: l.t('revue_erreur_chargement'),
        reessayer: l.t('retry'),
        onReessayer: () {
          // Une nouvelle WebView est créée et recharge la page
          setState(() {
            _erreur = false;
            _progression = 0;
          });
        },
      );
    }
    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(widget.url)),
          initialSettings: _reglages,
          onProgressChanged: (_, p) => setState(() => _progression = p / 100),
          onReceivedError: (_, requete, __) {
            if (requete.isForMainFrame ?? true) setState(() => _erreur = true);
          },
          shouldOverrideUrlLoading: (_, action) async {
            final uri = action.request.url;
            if (uri == null || uri.scheme == 'http' || uri.scheme == 'https' || uri.scheme == 'about') {
              return NavigationActionPolicy.ALLOW;
            }
            // mailto:, tel:, whatsapp:… → application du téléphone
            await launchUrl(uri, mode: LaunchMode.externalApplication);
            return NavigationActionPolicy.CANCEL;
          },
        ),
        if (_progression < 1)
          LinearProgressIndicator(
            value: _progression == 0 ? null : _progression,
            color: AppColors.vertPrimaire,
            backgroundColor: Colors.transparent,
          ),
      ],
    );
  }
}

// ── PDF ──
class _LecteurPdf extends StatefulWidget {
  final Revue revue;
  const _LecteurPdf({required this.revue});
  @override
  State<_LecteurPdf> createState() => _LecteurPdfState();
}

class _LecteurPdfState extends State<_LecteurPdf> {
  final _service = RevueService();
  PdfControllerPinch? _controleur;
  double? _progression;
  bool _erreur = false;
  int _page = 1;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _erreur = false;
      _progression = null;
    });
    try {
      final fichier = await _service.pdfLocal(
        widget.revue,
        progression: (p) {
          if (mounted) setState(() => _progression = p);
        },
      );
      if (!mounted) return;
      setState(() => _controleur = PdfControllerPinch(document: PdfDocument.openFile(fichier.path)));
    } catch (_) {
      if (mounted) setState(() => _erreur = true);
    }
  }

  @override
  void dispose() {
    _controleur?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_erreur) {
      return _Erreur(texte: l.t('revue_erreur_chargement'), reessayer: l.t('retry'), onReessayer: _charger);
    }
    if (_controleur == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(value: _progression, color: AppColors.vertClair),
            const SizedBox(height: 12),
            Text(
              _progression == null
                  ? l.t('revue_telechargement')
                  : '${l.t('revue_telechargement')} ${(_progression! * 100).round()} %',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }
    return Stack(
      children: [
        PdfViewPinch(
          controller: _controleur!,
          onDocumentLoaded: (doc) => setState(() => _total = doc.pagesCount),
          onPageChanged: (p) => setState(() => _page = p),
          onDocumentError: (_) => setState(() => _erreur = true),
        ),
        if (_total > 0)
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                child: Text('$_page / $_total', style: const TextStyle(color: Colors.white)),
              ),
            ),
          ),
      ],
    );
  }
}

class _Erreur extends StatelessWidget {
  final String texte;
  final String reessayer;
  final VoidCallback onReessayer;
  const _Erreur({required this.texte, required this.reessayer, required this.onReessayer});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.white70, size: 48),
          const SizedBox(height: 12),
          Text(texte, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center),
          TextButton(onPressed: onReessayer, child: Text(reessayer)),
        ],
      ),
    );
  }
}
