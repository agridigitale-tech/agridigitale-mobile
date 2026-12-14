// Lecteur d'une revue, à l'intérieur de l'app.
// Lien (FlipHTML5…) : vraie page web dans une WebView, animations de page comprises.
// PDF : téléchargé une fois, gardé sur le téléphone, lu avec zoom.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_tts/flutter_tts.dart';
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

/// Découpe un long texte en morceaux de phrases entières : Android refuse
/// les textes de plus de ~4000 caractères en un seul appel de synthèse vocale.
@visibleForTesting
List<String> decouperPourAudio(String texte, {int taille = 3000}) {
  final morceaux = <String>[];
  final tampon = StringBuffer();
  for (final phrase in texte.split(RegExp(r'(?<=[.!?…])\s+|\n+'))) {
    final p = phrase.trim();
    if (p.isEmpty) continue;
    if (tampon.length + p.length + 1 > taille && tampon.isNotEmpty) {
      morceaux.add(tampon.toString());
      tampon.clear();
    }
    // Phrase plus longue que la limite : coupée brutalement
    for (var i = 0; i < p.length; i += taille) {
      final bout = p.substring(i, i + taille > p.length ? p.length : i + taille);
      if (bout.length == taille) {
        morceaux.add(bout);
      } else {
        if (tampon.isNotEmpty) tampon.write(' ');
        tampon.write(bout);
      }
    }
  }
  if (tampon.isNotEmpty) morceaux.add(tampon.toString());
  return morceaux;
}

class _RevueLecteurScreenState extends State<RevueLecteurScreen> {
  bool _pleinEcran = false;
  final _tts = FlutterTts();
  bool _ecoute = false;
  bool _preparationAudio = false;

  Future<void> _basculerAudio() async {
    if (_ecoute) {
      setState(() => _ecoute = false);
      await _tts.stop();
      return;
    }
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _preparationAudio = true);
    String texte;
    try {
      texte = await RevueService().texte(widget.revue.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreurRevue(e))));
      if (mounted) setState(() => _preparationAudio = false);
      return;
    }
    if (!mounted) return;
    setState(() => _preparationAudio = false);
    if (texte.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.t('revue_pas_audio'))));
      return;
    }

    try {
      await _tts.awaitSpeakCompletion(true);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [IosTextToSpeechAudioCategoryOptions.defaultToSpeaker],
          IosTextToSpeechAudioMode.defaultMode,
        );
      }
      await _tts.setLanguage((await _tts.isLanguageAvailable('fr-FR')) == true ? 'fr-FR' : 'fr');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('[Revue] Initialisation TTS ignorée : $e');
    }

    setState(() => _ecoute = true);
    for (final morceau in decouperPourAudio('${widget.revue.titre}.\n$texte')) {
      if (!_ecoute || !mounted) break;
      await _tts.speak(morceau);
    }
    if (mounted) setState(() => _ecoute = false);
  }

  @override
  void dispose() {
    _ecoute = false;
    _tts.stop();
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
                if (widget.revue.aAudio)
                  _preparationAudio
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : IconButton(
                          icon: Icon(_ecoute ? Icons.stop_circle_outlined : Icons.headphones_rounded),
                          tooltip: AppLocalizations.of(context)
                              .t(_ecoute ? 'revue_arreter_audio' : 'revue_ecouter'),
                          onPressed: _basculerAudio,
                        ),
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
