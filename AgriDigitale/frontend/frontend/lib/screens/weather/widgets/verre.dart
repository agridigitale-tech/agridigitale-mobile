import 'dart:ui';
import 'package:flutter/material.dart';

/// Carte en verre dépoli, posée sur [FondPaysage].
class CarteVerre extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const CarteVerre({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => _Verre(
        contour: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
        ),
        child: Padding(padding: padding, child: child),
      );
}

/// Deux bulles de verre reliées par un col fin : le lieu à gauche, le temps à droite.
class DoubleBulleVerre extends StatelessWidget {
  final Widget gauche;
  final Widget droite;

  const DoubleBulleVerre({super.key, required this.gauche, required this.droite});

  @override
  Widget build(BuildContext context) => _Verre(
        contour: _BordDoubleBulle(side: BorderSide(color: Colors.white.withValues(alpha: 0.4))),
        child: SizedBox(
          height: MediaQuery.textScalerOf(context).scale(88),
          child: Row(
            children: [
              Expanded(flex: 47, child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 18, 8), child: gauche)),
              Expanded(flex: 53, child: Padding(padding: const EdgeInsets.fromLTRB(18, 8, 14, 8), child: droite)),
            ],
          ),
        ),
      );
}

class _Verre extends StatelessWidget {
  final ShapeBorder contour;
  final Widget child;

  const _Verre({required this.contour, required this.child});

  @override
  Widget build(BuildContext context) => ClipPath(
        clipper: ShapeBorderClipper(shape: contour),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: contour,
              // Voile sombre sous le reflet : garde le texte blanc lisible sur un ciel clair.
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x73406B5C), Color(0x8C1C4A5E)],
              ),
            ),
            child: child,
          ),
        ),
      );
}

class _BordDoubleBulle extends OutlinedBorder {
  const _BordDoubleBulle({super.side});

  static const _partGauche = 0.47;

  @override
  Path getOuterPath(Rect r, {TextDirection? textDirection}) {
    const rayon = Radius.circular(30);
    const demiCol = 16.0;
    const largeur = 34.0;
    final x = r.left + r.width * _partGauche;
    final y = r.center.dy;
    return Path()
      ..moveTo(r.left + 30, r.top)
      ..lineTo(x - largeur, r.top)
      ..cubicTo(x - 12, r.top, x - 14, y - demiCol, x, y - demiCol)
      ..cubicTo(x + 14, y - demiCol, x + 12, r.top, x + largeur, r.top)
      ..lineTo(r.right - 30, r.top)
      ..arcToPoint(Offset(r.right, r.top + 30), radius: rayon)
      ..lineTo(r.right, r.bottom - 30)
      ..arcToPoint(Offset(r.right - 30, r.bottom), radius: rayon)
      ..lineTo(x + largeur, r.bottom)
      ..cubicTo(x + 12, r.bottom, x + 14, y + demiCol, x, y + demiCol)
      ..cubicTo(x - 14, y + demiCol, x - 12, r.bottom, x - largeur, r.bottom)
      ..lineTo(r.left + 30, r.bottom)
      ..arcToPoint(Offset(r.left, r.bottom - 30), radius: rayon)
      ..lineTo(r.left, r.top + 30)
      ..arcToPoint(Offset(r.left + 30, r.top), radius: rayon)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      canvas.drawPath(getOuterPath(rect), side.toPaint());

  @override
  _BordDoubleBulle copyWith({BorderSide? side}) => _BordDoubleBulle(side: side ?? this.side);

  @override
  ShapeBorder scale(double t) => _BordDoubleBulle(side: side.scale(t));
}

/// Ciel et collines derrière les cartes, selon le temps qu'il fait.
class FondPaysage extends StatelessWidget {
  final bool jour;
  final bool mouille;

  const FondPaysage({super.key, required this.jour, required this.mouille});

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _Paysage(jour, mouille)));
}

class _Paysage extends CustomPainter {
  final bool jour;
  final bool mouille;

  const _Paysage(this.jour, this.mouille);

  @override
  void paint(Canvas canvas, Size t) {
    final ciel = !jour
        ? const [Color(0xFF0B1B3A), Color(0xFF274A6B)]
        : mouille
            ? const [Color(0xFF5F7F95), Color(0xFFA9BFCA)]
            : const [Color(0xFF2E8BE0), Color(0xFFBFE3FA)];
    final cadre = Offset.zero & t;
    canvas.drawRect(
      cadre,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: ciel,
          stops: const [0, 0.45],
        ).createShader(cadre),
    );

    final flou = Paint()
      ..color = Colors.white.withValues(alpha: jour ? 0.75 : 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    for (final (x, y, l) in const [(0.12, 0.05, 130.0), (0.85, 0.09, 170.0), (0.45, 0.17, 120.0)]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(t.width * x, t.height * y), width: l, height: l * 0.28), flou);
    }

    _colline(canvas, t, 0.24, 26, jour ? const Color(0xFF6FA98C) : const Color(0xFF1E4450));
    _colline(canvas, t, 0.33, -30, jour ? const Color(0xFF4C9A4F) : const Color(0xFF17403A));
    _colline(canvas, t, 0.50, 34, jour ? const Color(0xFF2F7F3A) : const Color(0xFF10332C));
    _colline(canvas, t, 0.74, -28, jour ? const Color(0xFF1C6A5C) : const Color(0xFF0C2A2E));
  }

  void _colline(Canvas canvas, Size t, double hauteur, double vague, Color couleur) {
    final y = t.height * hauteur;
    canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..cubicTo(t.width * 0.3, y - vague * 2, t.width * 0.6, y + vague * 2, t.width, y - vague)
        ..lineTo(t.width, t.height)
        ..lineTo(0, t.height)
        ..close(),
      Paint()..color = couleur,
    );
  }

  @override
  bool shouldRepaint(_Paysage o) => o.jour != jour || o.mouille != mouille;
}
