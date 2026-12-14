// Revues / magazines publiés depuis le panneau admin (onglet Revues).
// Lien (FlipHTML5…) : chargé directement par le téléphone dans une WebView.
// PDF : téléchargé une fois depuis le serveur puis gardé sur le téléphone.
import 'dart:io';
import 'package:dio/dio.dart' as dio_pkg;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';

class Revue {
  final String id;
  final String titre;
  final String description;
  final String type; // 'lien' ou 'pdf'
  final String? lien;
  final String? couverture;
  final int? taillePdf;
  final int ordre;
  final bool actif;
  final DateTime? dateMiseAJour;
  final DateTime? dateCreation;
  final bool aAudio;
  final String texteAudio; // rempli seulement dans la liste admin

  Revue.fromJson(Map<String, dynamic> j)
      : id = j['_id'] as String,
        titre = (j['titre'] ?? '') as String,
        description = (j['description'] ?? '') as String,
        type = (j['type'] ?? 'lien') as String,
        lien = j['lien'] as String?,
        couverture = j['couverture'] as String?,
        taillePdf = (j['taillePdf'] as num?)?.toInt(),
        ordre = (j['ordre'] as num?)?.toInt() ?? 0,
        actif = j['actif'] != false,
        dateMiseAJour = DateTime.tryParse('${j['updatedAt']}'),
        dateCreation = DateTime.tryParse('${j['createdAt']}'),
        aAudio = j['aAudio'] == true,
        texteAudio = (j['texteAudio'] ?? '') as String;

  bool get estPdf => type == 'pdf';
  String get urlPdf => '${ApiClient.baseUrl}/revues/$id/pdf';
}

// Message lisible : distingue l'absence de réseau d'une erreur du serveur
String messageErreurRevue(Object e) {
  if (e is dio_pkg.DioException) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    if (e.response != null) return 'Erreur du serveur (${e.response!.statusCode}). Réessaie plus tard.';
    return 'Connexion impossible. Vérifie ta connexion internet.';
  }
  return '$e';
}

class RevueService {
  final _dio = ApiClient().dio;

  static const _cleDerniereVue = 'revues_vues_jusqua';

  /// Revue la plus récente publiée après la dernière visite de l'onglet Revues (sinon null).
  static final nouveaute = ValueNotifier<Revue?>(null);

  Future<void> verifierNouveautes() async {
    try {
      final revues = await lister();
      final datees = revues.where((r) => r.dateCreation != null).toList();
      if (datees.isEmpty) return;
      final plusRecente = datees.reduce((a, b) => a.dateCreation!.isAfter(b.dateCreation!) ? a : b);
      final prefs = await SharedPreferences.getInstance();
      final vue = prefs.getInt(_cleDerniereVue) ?? 0;
      nouveaute.value = plusRecente.dateCreation!.millisecondsSinceEpoch > vue ? plusRecente : null;
    } catch (_) {
      // Pas d'indicateur si le serveur est injoignable
    }
  }

  Future<void> marquerVues() async {
    nouveaute.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_cleDerniereVue, DateTime.now().millisecondsSinceEpoch);
  }

  Future<List<Revue>> lister() async {
    final rep = await _dio.get('/revues');
    return (rep.data as List).map((e) => Revue.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Texte lu à voix haute (vide si la revue n'en a pas)
  Future<String> texte(String id) async {
    final rep = await _dio.get('/revues/$id/texte');
    return '${(rep.data as Map)['texte'] ?? ''}';
  }

  /// Chemin local du PDF ; le télécharge seulement s'il n'est pas déjà sur le téléphone.
  Future<File> pdfLocal(Revue revue, {void Function(double)? progression}) async {
    final dossier = Directory('${(await getApplicationSupportDirectory()).path}/revues');
    if (!await dossier.exists()) await dossier.create(recursive: true);
    // La date de mise à jour dans le nom invalide le cache si l'admin remplace la revue
    final version = revue.dateMiseAJour?.millisecondsSinceEpoch ?? 0;
    final fichier = File('${dossier.path}/${revue.id}_$version.pdf');
    if (await fichier.exists() && await fichier.length() > 0) return fichier;

    final temporaire = File('${fichier.path}.part');
    await _dio.download(
      '/revues/${revue.id}/pdf',
      temporaire.path,
      options: dio_pkg.Options(receiveTimeout: const Duration(minutes: 5)),
      onReceiveProgress: (recu, total) {
        if (total > 0) progression?.call(recu / total);
      },
    );
    // Supprime les anciennes versions de cette revue
    await for (final f in dossier.list()) {
      if (f is File && f.path.contains('/${revue.id}_')) await f.delete();
    }
    return temporaire.rename(fichier.path);
  }

  // ── Admin ──
  Future<List<Revue>> listerAdmin() async {
    final rep = await _dio.get('/revues/admin');
    return (rep.data as List).map((e) => Revue.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> creer({
    required String titre,
    required String description,
    required int ordre,
    String? lien,
    String? cheminPdf,
    String? couverture,
    String texteAudio = '',
    bool notifier = false,
    void Function(double)? progression,
  }) async {
    final champs = <String, dynamic>{
      'titre': titre,
      'description': description,
      'ordre': ordre.toString(),
      'texteAudio': texteAudio,
      'notifier': notifier.toString(),
      if (couverture != null && couverture.isNotEmpty) 'couverture': couverture,
    };
    if (cheminPdf != null) {
      champs['pdf'] = await dio_pkg.MultipartFile.fromFile(
        cheminPdf,
        filename: cheminPdf.split('/').last,
        contentType: dio_pkg.DioMediaType('application', 'pdf'),
      );
      await _dio.post(
        '/revues',
        data: dio_pkg.FormData.fromMap(champs),
        options: dio_pkg.Options(sendTimeout: const Duration(minutes: 10)),
        onSendProgress: (envoye, total) {
          if (total > 0) progression?.call(envoye / total);
        },
      );
    } else {
      await _dio.post('/revues', data: {...champs, 'lien': lien});
    }
  }

  Future<void> modifier(String id, Map<String, dynamic> champs) async {
    await _dio.put('/revues/$id', data: champs);
  }

  Future<void> supprimer(String id) async {
    await _dio.delete('/revues/$id');
  }
}
