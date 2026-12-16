import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/meteo.dart';
import '../screens/weather/models/carte_togo.dart';
import '../screens/weather/models/meteo_locale.dart';

/// Service dédié à la consultation météo (Open-Meteo)
class MeteoService {
  static const _cleCache = 'meteo_prefectures_cache';
  static const _urlPrevisions = 'https://api.open-meteo.com/v1/forecast';

  final _dio = ApiClient().dio;
  final _direct = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<Meteo> consulter() async {
    final rep = await _dio.get('/meteo');
    return Meteo.fromJson(rep.data);
  }

  /// Météo du moment dans toutes les préfectures, en un seul appel, par nom de préfecture.
  Future<Map<String, MeteoLocale>> recupererPrefectures(List<Prefecture> prefectures) async {
    final rep = await _direct.get(_urlPrevisions, queryParameters: {
      'latitude': prefectures.map((p) => p.lat).join(','),
      'longitude': prefectures.map((p) => p.lon).join(','),
      'current': 'temperature_2m,relative_humidity_2m,dew_point_2m,weather_code,'
          'precipitation,cloud_cover,wind_speed_10m,is_day',
      'timezone': 'Africa/Lome',
    });
    final brut = {
      for (final (i, p) in prefectures.indexed) p.nom: (rep.data as List)[i]['current'],
    };
    final meteo = _lire(brut);
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_cleCache, jsonEncode(brut));
    return meteo;
  }

  /// Dernière météo réellement reçue, pour l'affichage hors ligne. L'heure affichée en montre l'âge.
  Future<Map<String, MeteoLocale>> dernieresConnues() async {
    final sp = await SharedPreferences.getInstance();
    final cache = sp.getString(_cleCache);
    return cache == null ? {} : _lire(jsonDecode(cache) as Map<String, dynamic>);
  }

  Map<String, MeteoLocale> _lire(Map<String, dynamic> brut) => brut.map(
      (nom, c) => MapEntry(nom, MeteoLocale.depuisOpenMeteo(c as Map<String, dynamic>)));

  Future<DetailsMeteo> recupererDetails(Prefecture p) async {
    final rep = await _direct.get(_urlPrevisions, queryParameters: {
      'latitude': p.lat,
      'longitude': p.lon,
      'current': 'soil_moisture_3_to_9cm',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,'
          'precipitation_sum,cloud_cover_mean,uv_index_max,sunshine_duration',
      'timezone': 'Africa/Lome',
    });
    return DetailsMeteo.depuisOpenMeteo(rep.data as Map<String, dynamic>);
  }

  /// Cherche une localité togolaise et renvoie ses coordonnées, ou null si elle est inconnue.
  Future<({double lat, double lon})?> chercherLocalite(String nom) async {
    final rep = await _direct.get('https://geocoding-api.open-meteo.com/v1/search', queryParameters: {
      'name': nom,
      'count': 1,
      'language': 'fr',
      'countryCode': 'TG',
    });
    final r = (rep.data['results'] as List?)?.firstOrNull;
    return r == null
        ? null
        : (lat: (r['latitude'] as num).toDouble(), lon: (r['longitude'] as num).toDouble());
  }
}
