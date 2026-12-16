import 'package:flutter/services.dart';

/// Position approximative du téléphone, lue par le code natif (MainActivity / AppDelegate).
/// Pas de paquet `geolocator` : son service de premier plan fait rejeter l'app par Google Play.
class PositionService {
  static const _canal = MethodChannel('agridigitale/position');

  /// Renvoie null si l'utilisateur refuse ou si la position est introuvable.
  static Future<({double lat, double lon})?> obtenir() async {
    try {
      final p = await _canal.invokeListMethod<double>('obtenir');
      return p == null ? null : (lat: p[0], lon: p[1]);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
