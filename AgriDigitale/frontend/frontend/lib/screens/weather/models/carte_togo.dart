import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/services.dart' show rootBundle;

/// Une préfecture : son contour sur la carte et le point où sa météo est lue.
class Prefecture {
  final String nom;
  final String region;
  final String chefLieu;
  final double lat;
  final double lon;

  /// Point intérieur le plus dégagé, où poser le nom et l'icône.
  final Offset etiquette;
  final Path contour;

  Prefecture({
    required this.nom,
    required this.region,
    required this.chefLieu,
    required this.lat,
    required this.lon,
    required this.etiquette,
    required this.contour,
  });
}

/// Fond de carte embarqué (hors ligne). Les tracés sont en degrés projetés : voir [projeter].
class CarteTogo {
  static const _asset = 'assets/data/meteo/togo_carte.json';

  /// À la latitude du Togo, un degré de longitude est un peu plus court qu'un degré de latitude.
  static final _echelleLon = math.cos(8.6 * math.pi / 180);

  final List<Prefecture> prefectures;
  final Path pays;
  final Path routes;
  final Path limitesRegions;

  CarteTogo._(this.prefectures, this.pays, this.routes, this.limitesRegions);

  static Future<CarteTogo>? _cache;
  static Future<CarteTogo> charger() => _cache ??=
      rootBundle.loadString(_asset).then((s) => CarteTogo.depuisJson(jsonDecode(s) as Map<String, dynamic>));

  static Offset projeter(double lat, double lon) => Offset(lon * _echelleLon, -lat);

  factory CarteTogo.depuisJson(Map<String, dynamic> json) => CarteTogo._(
        [
          for (final p in json['prefectures'] as List)
            Prefecture(
              nom: p['nom'] as String,
              region: p['region'] as String,
              chefLieu: p['chefLieu'] as String,
              lat: (p['lat'] as num).toDouble(),
              lon: (p['lon'] as num).toDouble(),
              etiquette: projeter((p['etiquette'][1] as num).toDouble(), (p['etiquette'][0] as num).toDouble()),
              contour: _trace([p['contour']], ferme: true),
            ),
        ],
        _trace(json['pays'] as List, ferme: true),
        _trace(json['routes'] as List),
        _trace(json['limites'] as List),
      );

  /// Chaque ligne est une suite plate `lon, lat, lon, lat…`.
  static Path _trace(List lignes, {bool ferme = false}) {
    final path = Path();
    for (final ligne in lignes) {
      final l = ligne as List;
      path.addPolygon([
        for (var i = 0; i < l.length; i += 2)
          projeter((l[i + 1] as num).toDouble(), (l[i] as num).toDouble()),
      ], ferme);
    }
    return path;
  }

  Prefecture? prefectureEn(Offset point) {
    for (final p in prefectures) {
      if (p.contour.contains(point)) return p;
    }
    return null;
  }

  Prefecture? parNom(String? nom) {
    for (final p in prefectures) {
      if (p.nom == nom) return p;
    }
    return null;
  }

  Prefecture get lome => parNom('Lomé')!;

  Rect cadreRegion(String region) => prefectures
      .where((p) => p.region == region)
      .map((p) => p.contour.getBounds())
      .reduce((a, b) => a.expandToInclude(b));

  late final Rect cadre =
      prefectures.map((p) => p.contour.getBounds()).reduce((a, b) => a.expandToInclude(b));
}
