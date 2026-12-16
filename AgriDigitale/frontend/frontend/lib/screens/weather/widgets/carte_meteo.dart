import 'dart:math' as math;
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import '../../../core/design/app_colors.dart';
import '../models/carte_togo.dart';
import '../models/meteo_locale.dart';

/// Carte du Togo : régions de loin, préfectures et leur temps animé de près.
class CarteMeteo extends StatefulWidget {
  final CarteTogo carte;
  final Map<String, MeteoLocale> meteo;
  final Prefecture selection;
  final ValueChanged<Prefecture> onSelection;

  const CarteMeteo({
    super.key,
    required this.carte,
    required this.meteo,
    required this.selection,
    required this.onSelection,
  });

  @override
  State<CarteMeteo> createState() => _CarteMeteoState();
}

class _CarteMeteoState extends State<CarteMeteo> with SingleTickerProviderStateMixin {
  static const _hauteur = 400.0;

  /// Pixels par degré : à partir d'ici, on montre les préfectures au lieu des régions.
  static const _zoomPrefectures = 150.0;
  static const _zoomLocal = 370.0;
  static const _zoomMax = 2500.0;

  late final AnimationController _vol =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  Size _taille = Size.zero;
  late Offset _centre = widget.carte.cadre.center;
  double _zoom = 0;

  double _zoomDepart = 0;
  Offset _pointDepart = Offset.zero;
  Offset _origine = Offset.zero;
  bool _aBouge = false;

  double get _zoomMin => _zoomPour(widget.carte.cadre);
  bool get _detail => _zoom >= _zoomPrefectures;

  Prefecture get _regionVue => widget.carte.prefectureEn(_centre) ?? widget.selection;

  double _zoomPour(Rect r) => 0.9 * math.min(_taille.width / r.width, _taille.height / r.height);
  Offset _ecran(Offset carte) => (carte - _centre) * _zoom + _taille.center(Offset.zero);
  Offset _surCarte(Offset ecran) => (ecran - _taille.center(Offset.zero)) / _zoom + _centre;

  @override
  void didUpdateWidget(CarteMeteo ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.selection != widget.selection) _allerASelection();
  }

  @override
  void dispose() {
    _vol.dispose();
    super.dispose();
  }

  void _cadrer(Offset centre, double zoom) {
    final z = zoom.clamp(_zoomMin, _zoomMax);
    final cadre = widget.carte.cadre;
    // Garde le Togo à l'écran : près de la côte, la vue glisse vers les terres plutôt que vers la mer.
    double borner(double v, double min, double max, double ecran) {
      final marge = ecran / z / 2 * (0.65 + 0.35 * _zoomMin / z);
      return min + marge > max - marge ? (min + max) / 2 : v.clamp(min + marge, max - marge);
    }

    setState(() {
      _zoom = z;
      _centre = Offset(
        borner(centre.dx, cadre.left, cadre.right, _taille.width),
        borner(centre.dy, cadre.top, cadre.bottom, _taille.height),
      );
    });
  }

  Future<void> _voler(Offset centre, double zoom) async {
    if (_taille.isEmpty) return;
    final c = Tween(begin: _centre, end: centre);
    // Interpolation logarithmique : la vitesse de zoom paraît constante.
    final z = Tween(begin: math.log(_zoom), end: math.log(zoom));
    final courbe = CurvedAnimation(parent: _vol, curve: Curves.easeInOutCubic);
    void image() => _cadrer(c.evaluate(courbe), math.exp(z.evaluate(courbe)));
    _vol
      ..stop()
      ..value = 0;
    courbe.addListener(image);
    try {
      await _vol.forward().orCancel;
    } on TickerCanceled {
      // Un geste ou un autre déplacement a pris le relais.
    } finally {
      courbe.dispose();
    }
  }

  void _allerASelection() {
    final s = widget.selection;
    _voler(s.contour.getBounds().center, math.min(_zoomLocal, _zoomPour(s.contour.getBounds())));
  }

  void _allerARegion(String region) {
    final cadre = widget.carte.cadreRegion(region);
    _voler(cadre.center, math.max(_zoomPour(cadre), _zoomPrefectures));
  }

  void _toucher(Offset ecran) {
    final p = widget.carte.prefectureEn(_surCarte(ecran));
    if (p == null) return;
    HapticFeedback.selectionClick();
    if (_detail) {
      widget.onSelection(p);
    } else {
      _allerARegion(p.region);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: _hauteur,
        child: LayoutBuilder(builder: (context, c) {
          final taille = c.biggest;
          if (taille != _taille) {
            final premiere = _taille.isEmpty;
            _taille = taille;
            if (premiere) {
              _zoom = _zoomMin;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _allerASelection();
              });
            }
          }
          return Stack(
            children: [
              Positioned.fill(child: _gestes(sombre)),
              ..._detail ? _etiquettesPrefectures() : _etiquettesRegions(),
              Positioned(right: 10, top: 10, child: _boutons()),
              Positioned(left: 10, bottom: 10, child: _vignette()),
              Positioned(
                left: 10,
                top: 10,
                child: _Pastille(
                  child: Text(
                    _detail ? 'Région ${_regionVue.region}' : 'Touchez une région',
                    style: const TextStyle(fontSize: 11, color: AppColors.texteFort, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _gestes(bool sombre) => RawGestureDetector(
        gestures: {
          _GesteCarte: GestureRecognizerFactoryWithHandlers<_GesteCarte>(
            _GesteCarte.new,
            (g) => g
              ..onStart = (d) {
                _vol.stop();
                _aBouge = false;
                _zoomDepart = _zoom;
                _pointDepart = _surCarte(d.localFocalPoint);
                _origine = d.localFocalPoint;
              }
              ..onUpdate = (d) {
                if (!_aBouge && d.pointerCount == 1 && (d.localFocalPoint - _origine).distance < kTouchSlop) return;
                _aBouge = true;
                final zoom = (_zoomDepart * d.scale).clamp(_zoomMin, _zoomMax);
                // Le point touché reste sous les doigts.
                _cadrer(_pointDepart - (d.localFocalPoint - _taille.center(Offset.zero)) / zoom, zoom);
              }
              ..onEnd = (_) {
                if (!_aBouge) _toucher(_origine);
                _aBouge = true;
              },
          ),
        },
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _PeintreCarte(
              carte: widget.carte,
              pluie: {
                for (final p in widget.carte.prefectures)
                  if (widget.meteo[p.nom]?.temps.mouille ?? false) p.nom,
              },
              selection: widget.selection,
              centre: _centre,
              zoom: _zoom,
              detail: _detail,
              sombre: sombre,
            ),
          ),
        ),
      );

  List<Widget> _etiquettesPrefectures() {
    final s = widget.selection;
    // La sélection puis les préfectures sous la pluie passent avant les autres.
    int rang(Prefecture p) => p == s ? 0 : (widget.meteo[p.nom]?.temps.mouille ?? false ? 1 : 2);
    final ordre = [...widget.carte.prefectures]..sort((a, b) => rang(a).compareTo(rang(b)));
    final pris = <Rect>[];
    final visibles = <Widget>[];
    for (final p in ordre) {
      final base = Rect.fromCenter(center: _ecran(p.etiquette), width: 70, height: 64);
      if (!(Offset.zero & _taille).overlaps(base)) continue;
      // Place prise (Lomé et Golfe se touchent) : on décale un peu, sinon le nom attend un zoom.
      final libres = [0.0, -24.0, 24.0, -40.0, 40.0]
          .map((dy) => base.translate(0, dy))
          .where((r) => !pris.any(r.overlaps));
      if (libres.isEmpty) continue;
      final cadre = libres.first;
      pris.add(cadre);
      final m = widget.meteo[p.nom];
      visibles.add(_poser(
        p.nom,
        cadre,
        _Etiquette(
          nom: p.nom,
          temps: m?.temps,
          detail: m == null ? '—' : '${m.temperature.round()}°',
          accent: p == s,
        ),
      ));
    }
    return visibles;
  }

  List<Widget> _etiquettesRegions() => [
        for (final region in {for (final p in widget.carte.prefectures) p.region})
          () {
            final membres = widget.carte.prefectures.where((p) => p.region == region);
            final temps = membres.map((p) => widget.meteo[p.nom]?.temps).nonNulls.toList();
            final sousPluie = temps.where((t) => t.mouille).length;
            return _poser(
              region,
              Rect.fromCenter(center: _ecran(widget.carte.cadreRegion(region).center), width: 96, height: 66),
              _Etiquette(
                nom: region,
                temps: _dominant(temps),
                detail: temps.isEmpty ? '—' : (sousPluie == 0 ? 'sec' : 'pluie $sousPluie/${temps.length}'),
                accent: region == widget.selection.region,
              ),
            );
          }(),
      ];

  /// Temps le plus fréquent : une seule préfecture sous la pluie ne fait pas pleuvoir sur la région.
  static Temps? _dominant(List<Temps> temps) {
    if (temps.isEmpty) return null;
    final nb = <Temps, int>{};
    for (final t in temps) {
      nb[t] = (nb[t] ?? 0) + 1;
    }
    return nb.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  Widget _poser(String cle, Rect cadre, Widget enfant) => Positioned.fromRect(
        key: ValueKey(cle),
        rect: cadre,
        child: IgnorePointer(child: enfant),
      );

  Widget _boutons() => Column(
        children: [
          _bouton(Icons.add, 'Zoomer', () => _voler(_centre, math.min(_zoom * 2, _zoomMax))),
          const SizedBox(height: 6),
          _bouton(Icons.remove, 'Dézoomer', () => _voler(_centre, math.max(_zoom / 2, _zoomMin))),
          const SizedBox(height: 6),
          _bouton(Icons.my_location, 'Revenir à ${widget.selection.nom}', _allerASelection),
        ],
      );

  Widget _bouton(IconData icone, String aide, VoidCallback action) => Material(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        child: IconButton(
          icon: Icon(icone, size: 20, color: AppColors.vertFonce),
          tooltip: aide,
          visualDensity: VisualDensity.compact,
          onPressed: action,
        ),
      );

  Widget _vignette() => Semantics(
        button: true,
        label: 'Voir tout le Togo',
        child: GestureDetector(
          onTap: () => _voler(widget.carte.cadre.center, _zoomMin),
          child: _Pastille(
            child: CustomPaint(
              size: const Size(38, 84),
              painter: _PeintreVignette(widget.carte, widget.selection.region),
            ),
          ),
        ),
      );
}

/// Prend le doigt dès le contact : sinon la page défile au lieu de déplacer la carte.
class _GesteCarte extends ScaleGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _Pastille extends StatelessWidget {
  final Widget child;
  const _Pastille({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(10),
        ),
        child: child,
      );
}

class _Etiquette extends StatelessWidget {
  final String nom;
  final Temps? temps;
  final String detail;
  final bool accent;

  const _Etiquette({required this.nom, required this.temps, required this.detail, required this.accent});

  @override
  Widget build(BuildContext context) {
    const halo = [Shadow(color: Colors.white, blurRadius: 4), Shadow(color: Colors.white, blurRadius: 8)];
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (temps != null) AnimationTemps(temps!, taille: 38),
          Text(
            nom,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12,
              height: 1.1,
              fontWeight: accent ? FontWeight.w900 : FontWeight.w700,
              color: accent ? AppColors.vertFonce : AppColors.texteFort,
              shadows: halo,
            ),
          ),
          Text(
            detail,
            style: const TextStyle(
                fontSize: 12, height: 1.1, fontWeight: FontWeight.w600, color: AppColors.texteFort, shadows: halo),
          ),
        ],
      ),
    );
  }
}

/// Icône météo animée, figée si l'utilisateur a réduit les animations.
class AnimationTemps extends StatelessWidget {
  final Temps temps;
  final double taille;

  const AnimationTemps(this.temps, {super.key, required this.taille});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: Lottie.asset(
          temps.animation,
          width: taille,
          height: taille,
          animate: !MediaQuery.disableAnimationsOf(context),
        ),
      );
}

class _PeintreCarte extends CustomPainter {
  final CarteTogo carte;
  final Set<String> pluie;
  final Prefecture selection;
  final Offset centre;
  final double zoom;
  final bool detail;
  final bool sombre;

  _PeintreCarte({
    required this.carte,
    required this.pluie,
    required this.selection,
    required this.centre,
    required this.zoom,
    required this.detail,
    required this.sombre,
  });

  @override
  void paint(Canvas canvas, Size taille) {
    Paint trait(Color c, double px) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = px / zoom
      ..color = c;

    canvas.drawColor(sombre ? const Color(0xFF2A5F86) : const Color(0xFF8CCBEF), BlendMode.src);
    canvas
      ..save()
      ..translate(taille.width / 2, taille.height / 2)
      ..scale(zoom)
      ..translate(-centre.dx, -centre.dy)
      ..drawPath(carte.pays, Paint()..color = sombre ? const Color(0xFF8A948C) : const Color(0xFFE6EBE2))
      ..drawPath(carte.pays, trait(const Color(0xFF9AA79B), 1));

    for (final p in carte.prefectures) {
      final couleur = pluie.contains(p.nom)
          ? const Color(0xFF6AA9E0)
          : p.region == selection.region
              ? const Color(0xFFA5DB8E)
              : const Color(0xFFC9E6BE);
      canvas.drawPath(p.contour, Paint()..color = couleur);
    }
    canvas.drawPath(carte.routes, trait(const Color(0xFFE9BE55), detail ? 2 : 1));
    if (detail) {
      for (final p in carte.prefectures) {
        canvas.drawPath(p.contour, trait(Colors.white, 1.2));
      }
    }
    canvas
      ..drawPath(carte.limitesRegions, trait(const Color(0xFF2E7D4A), 2))
      ..drawPath(selection.contour, trait(const Color(0xFFE5532D), 3))
      ..restore();

    _nomDeLieu(canvas, taille, 'GHANA', CarteTogo.projeter(7.6, -0.2));
    _nomDeLieu(canvas, taille, 'BÉNIN', CarteTogo.projeter(7.6, 2.1));
    _nomDeLieu(canvas, taille, 'Golfe de Guinée', CarteTogo.projeter(5.98, 1.45), mer: true);
  }

  void _nomDeLieu(Canvas canvas, Size taille, String nom, Offset point, {bool mer = false}) {
    final texte = TextPainter(
      text: TextSpan(
        text: nom,
        style: TextStyle(
          fontSize: 11,
          letterSpacing: mer ? 0 : 2,
          fontStyle: mer ? FontStyle.italic : FontStyle.normal,
          color: mer ? (sombre ? Colors.white70 : const Color(0xFF1F5F8B)) : const Color(0xFF5E6B60),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    texte.paint(canvas, (point - centre) * zoom + taille.center(Offset.zero) - texte.size.center(Offset.zero));
    texte.dispose();
  }

  @override
  bool shouldRepaint(_PeintreCarte o) =>
      o.centre != centre ||
      o.zoom != zoom ||
      o.selection != selection ||
      o.sombre != sombre ||
      !setEquals(o.pluie, pluie);
}

class _PeintreVignette extends CustomPainter {
  final CarteTogo carte;
  final String region;

  _PeintreVignette(this.carte, this.region);

  @override
  void paint(Canvas canvas, Size taille) {
    final cadre = carte.cadre;
    final zoom = math.min(taille.width / cadre.width, taille.height / cadre.height);
    canvas
      ..translate(taille.width / 2, taille.height / 2)
      ..scale(zoom)
      ..translate(-cadre.center.dx, -cadre.center.dy);
    for (final p in carte.prefectures) {
      canvas.drawPath(
        p.contour,
        Paint()..color = p.region == region ? const Color(0xFFE5532D) : const Color(0xFF9CCB8F),
      );
    }
  }

  @override
  bool shouldRepaint(_PeintreVignette o) => o.region != region;
}
