import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agridigitale/models/quiz_game_models.dart';
import 'package:agridigitale/services/quiz_sound_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'quiz_reglage_musique': true,
      'quiz_reglage_effets_sonores': true,
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall methodCall) async => 1,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall methodCall) async => 1,
    );
  });

  test('QuizSoundService - bascule d\'ambiance Maraîchage, Vivrier et retour son habituel', () async {
    final soundService = QuizSoundService();
    await soundService.init();

    // 1. Initialement au Hub : son habituel
    await soundService.revenirSonHabituel();
    expect(soundService.filiereActive, isNull);
    expect(soundService.estSurEcranJeu, isTrue);

    // 2. Clic sur Maraîchage depuis le Hub des projets agricoles
    await soundService.playFiliereBgm(FiliereType.maraichage);
    expect(soundService.filiereActive, FiliereType.maraichage);
    expect(soundService.estSurEcranJeu, isTrue);

    // 3. Clic sur Vivrier depuis le Hub
    await soundService.playFiliereBgm(FiliereType.vivrier);
    expect(soundService.filiereActive, FiliereType.vivrier);
    expect(soundService.estSurEcranJeu, isTrue);

    // 4. Sortie de la culture et retour sur la page du projet agricole (Hub)
    await soundService.revenirSonHabituel();
    expect(soundService.filiereActive, isNull);
    expect(soundService.estSurEcranJeu, isTrue);

    // 5. Sortie complète du jeu vers un autre onglet (Home, Météo...)
    soundService.setEstSurEcranJeu(false);
    expect(soundService.estSurEcranJeu, isFalse);

    // Nettoyage
    soundService.stopAll();
  });
}
