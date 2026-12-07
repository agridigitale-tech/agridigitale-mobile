// Service audio et de réglages officiel pour le Quiz Jungle Adventure.
// - Persistance SharedPreferences (effets sonores, ambiance rivière & oiseaux, kalimba/marimba, lecture vocale, vibrations)
// - Gestion stricte du cycle de vie (WidgetsBindingObserver) : coupe net la musique dès la sortie de l'application
// - Suivi d'état d'écran (_estSurEcranJeu) : coupe la musique dès qu'on navigue vers d'autres écrans hors jeu
// - Gestion résiliente des lecteurs audio (recréation automatique si libérés)
// - Méthode stopAll() pour couper tous les sons
// - ChangeNotifier pour mise à jour instantanée des écrans et composants
import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quiz_game_models.dart';

class QuizSoundService extends ChangeNotifier with WidgetsBindingObserver {
  static final QuizSoundService _instance = QuizSoundService._internal();
  factory QuizSoundService() => _instance;
  QuizSoundService._internal() {
    WidgetsBinding.instance.addObserver(this);
    chargerReglages();
  }

  static const String _kKeyEffetsSonores = 'quiz_reglage_effets_sonores';
  static const String _kKeyLectureVocale = 'quiz_reglage_lecture_vocale';
  static const String _kKeyVibrations = 'quiz_reglage_vibrations';
  static const String _kKeyMusique = 'quiz_reglage_musique';
  static const String _kKeyTypeMusique = 'quiz_reglage_type_musique';

  AudioPlayer? _tickPlayer;
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _pertePlayer;
  AudioPlayer? _bgmPlayer;
  final List<AudioPlayer> _ambianceBeds =
      List.generate(2, (_) => AudioPlayer());
  final List<AudioPlayer> _ambianceClips =
      List.generate(4, (_) => AudioPlayer());
  final Random _random = Random();
  Timer? _timerAmbiance;
  int _generationAmbiance = 0;
  int _indexLecteurAmbiance = 0;
  String? _dernierClipAmbiance;
  bool _ambianceDynamicActive = false;

  static const List<String> _bedsMaraichageForet = [
    'sounds/maraichage/bed_foret_01.mp3',
    'sounds/maraichage/bed_foret_02.mp3',
  ];
  static const List<String> _bedsMaraichageRuisseau = [
    'sounds/maraichage/bed_ruisseau_01.mp3',
    'sounds/maraichage/bed_ruisseau_02.mp3',
  ];
  static const List<_ClipAmbiance> _clipsMaraichage = [
    _ClipAmbiance('sounds/maraichage/oiseaux_01.mp3', 0.32),
    _ClipAmbiance('sounds/maraichage/oiseaux_02.mp3', 0.32),
    _ClipAmbiance('sounds/maraichage/oiseaux_03.mp3', 0.32),
    _ClipAmbiance('sounds/maraichage/coq.mp3', 0.32),
    _ClipAmbiance('sounds/maraichage/rougegorge.mp3', 0.34),
    _ClipAmbiance('sounds/maraichage/grillons_01.mp3', 0.26),
    _ClipAmbiance('sounds/maraichage/grillons_02.mp3', 0.26),
    _ClipAmbiance('sounds/maraichage/mouche_01.mp3', 0.18),
    _ClipAmbiance('sounds/maraichage/mouche_02.mp3', 0.18),
    _ClipAmbiance('sounds/maraichage/pas_eau_01.mp3', 0.26),
    _ClipAmbiance('sounds/maraichage/pas_eau_02.mp3', 0.26),
    _ClipAmbiance('sounds/maraichage/arrosage_01.mp3', 0.30),
    _ClipAmbiance('sounds/maraichage/arrosage_02.mp3', 0.30),
    _ClipAmbiance('sounds/maraichage/vent_01.mp3', 0.28),
    _ClipAmbiance('sounds/maraichage/vent_02.mp3', 0.28),
  ];

  static const List<String> _bedsVivrierChamps = [
    'sounds/vivrier/bed_champ_01.mp3',
    'sounds/vivrier/bed_champ_02.mp3',
  ];
  static const List<String> _bedsVivrierMare = [
    'sounds/vivrier/bed_mare_01.mp3',
    'sounds/vivrier/bed_mare_02.mp3',
  ];
  static const List<_ClipAmbiance> _clipsVivrier = [
    _ClipAmbiance('sounds/vivrier/cigale_01.mp3', 0.32),
    _ClipAmbiance('sounds/vivrier/cigale_02.mp3', 0.32),
    _ClipAmbiance('sounds/vivrier/grillons_01.mp3', 0.28),
    _ClipAmbiance('sounds/vivrier/grillons_02.mp3', 0.28),
    _ClipAmbiance('sounds/vivrier/orage_lointain_01.mp3', 0.32),
    _ClipAmbiance('sounds/vivrier/orage_lointain_02.mp3', 0.32),
    _ClipAmbiance('sounds/vivrier/pluie_douce_01.mp3', 0.28),
    _ClipAmbiance('sounds/vivrier/pluie_douce_02.mp3', 0.28),
  ];

  bool _soundEnabled = true;
  bool _voiceEnabled = true;
  bool _hapticsEnabled = true;
  bool _musicEnabled = true;
  // Par défaut : rivière qui coule avec gazouillis d'oiseaux doux
  String _musicType = 'riviere'; // 'riviere', 'kalimba', 'marimba'
  bool _estSurEcranJeu = false;
  FiliereType? _filiereActive;

  bool get soundEnabled => _soundEnabled;
  bool get voiceEnabled => _voiceEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get musicEnabled => _musicEnabled;
  String get musicType => _musicType;
  bool get estSurEcranJeu => _estSurEcranJeu;
  FiliereType? get filiereActive => _filiereActive;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      // L'utilisateur quitte l'application ou l'envoie en arrière-plan : coupure immédiate
      stopBgm();
    } else if (state == AppLifecycleState.resumed) {
      // Reprise uniquement si on est activement sur un écran de jeu
      if (_estSurEcranJeu && _musicEnabled) {
        final filiere = _filiereActive;
        if (filiere != null) {
          playFiliereBgm(filiere);
        } else {
          playBgm();
        }
      }
    }
  }

  /// Indique si l'utilisateur est actuellement sur un écran de jeu (Quiz, Niveaux, Accueil Jeu).
  /// Coupe instantanément la musique dès qu'on passe sur un autre écran (Home, Météo, etc.).
  void setEstSurEcranJeu(bool valeur) {
    _estSurEcranJeu = valeur;
    if (!valeur) {
      stopBgm();
    } else if (_musicEnabled) {
      final filiere = _filiereActive;
      if (filiere != null) {
        playFiliereBgm(filiere);
      } else {
        playBgm();
      }
    }
  }

  Future<void> chargerReglages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled = prefs.getBool(_kKeyEffetsSonores) ?? true;
      _voiceEnabled = prefs.getBool(_kKeyLectureVocale) ?? true;
      _hapticsEnabled = prefs.getBool(_kKeyVibrations) ?? true;
      _musicEnabled = prefs.getBool(_kKeyMusique) ?? true;
      _musicType = prefs.getString(_kKeyTypeMusique) ?? 'riviere';
      notifyListeners();
    } catch (_) {
      _soundEnabled = true;
      _voiceEnabled = true;
      _hapticsEnabled = true;
      _musicEnabled = true;
      _musicType = 'riviere';
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    notifyListeners();
    if (!value) {
      try {
        _tickPlayer?.stop();
        _sfxPlayer?.stop();
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kKeyEffetsSonores, value);
    } catch (_) {}
  }

  Future<void> setMusicEnabled(bool value) async {
    _musicEnabled = value;
    notifyListeners();
    if (value && _estSurEcranJeu) {
      final filiere = _filiereActive;
      if (filiere != null) {
        await playFiliereBgm(filiere);
      } else {
        await playBgm();
      }
    } else {
      await stopBgm();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kKeyMusique, value);
    } catch (_) {}
  }

  Future<void> setMusicType(String type) async {
    _musicType = type;
    notifyListeners();
    if (_musicEnabled && _estSurEcranJeu) {
      final filiere = _filiereActive;
      if (filiere != null) {
        await playFiliereBgm(filiere);
      } else {
        await stopBgm();
        await playBgm();
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kKeyTypeMusique, type);
    } catch (_) {}
  }

  Future<void> setVoiceEnabled(bool value) async {
    _voiceEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kKeyLectureVocale, value);
    } catch (_) {}
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kKeyVibrations, value);
    } catch (_) {}
  }

  AudioPlayer _getTickPlayer() {
    _tickPlayer ??= AudioPlayer();
    return _tickPlayer!;
  }

  AudioPlayer _getSfxPlayer() {
    _sfxPlayer ??= AudioPlayer();
    return _sfxPlayer!;
  }

  AudioPlayer _getBgmPlayer() {
    _bgmPlayer ??= AudioPlayer();
    return _bgmPlayer!;
  }

  Future<void> init() async {
    await chargerReglages();
    try {
      await _getTickPlayer().setReleaseMode(ReleaseMode.stop);
      await _getSfxPlayer().setReleaseMode(ReleaseMode.stop);
      await _getBgmPlayer().setReleaseMode(ReleaseMode.loop);
    } catch (_) {}
  }

  /// Joue la boucle de relaxation (Bruit de rivière & oiseaux doux par défaut)
  Future<void> playBgm({String? assetPath}) async {
    if (!_musicEnabled) {
      await stopBgm();
      return;
    }
    if (_ambianceDynamicActive) {
      await _arreterAmbianceFiliere();
    }
    String path;
    if (assetPath != null) {
      path = assetPath;
    } else {
      switch (_musicType) {
        case 'kalimba':
          path = 'sounds/quiz_jungle_kalimba_loop.mp3';
          break;
        case 'marimba':
          path = 'sounds/quiz_jungle_marimba_loop.mp3';
          break;
        case 'riviere':
        default:
          path = 'sounds/quiz_jungle_river_birds_loop.mp3';
          break;
      }
    }

    try {
      final player = _getBgmPlayer();
      if (player.state == PlayerState.playing) {
        return; // Déjà en cours de lecture continue
      }
      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(0.35); // Volume de fond doux et reposant
      await player.play(AssetSource(path));
    } catch (_) {
      try {
        _bgmPlayer = AudioPlayer();
        await _bgmPlayer!.setReleaseMode(ReleaseMode.loop);
        await _bgmPlayer!.setVolume(0.35);
        await _bgmPlayer!.play(AssetSource(path));
      } catch (_) {}
    }
  }

  Future<void> stopBgm() async {
    await _arreterAmbianceFiliere();
    try {
      await _bgmPlayer?.stop();
    } catch (_) {}
  }

  Future<void> pauseBgm() async {
    try {
      await _bgmPlayer?.pause();
    } catch (_) {}
  }

  Future<void> resumeBgm() async {
    if (!_musicEnabled) return;
    final filiere = _filiereActive;
    if (filiere != null && _estSurEcranJeu) {
      await playFiliereBgm(filiere);
      return;
    }
    try {
      await _bgmPlayer?.resume();
    } catch (_) {
      await playBgm();
    }
  }

  Future<void> playTick({double volume = 0.5}) async {
    if (!_soundEnabled) return;
    try {
      final player = _getTickPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/quiz_clock_tick.wav'), volume: volume);
    } catch (_) {
      try {
        _tickPlayer = AudioPlayer();
        await _tickPlayer!.play(AssetSource('sounds/quiz_clock_tick.wav'), volume: volume);
      } catch (_) {}
    }
  }

  Future<void> playCorrect() async {
    if (!_soundEnabled) return;
    try {
      final player = _getSfxPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/quiz_correct.wav'), volume: 0.9);
    } catch (_) {
      try {
        _sfxPlayer = AudioPlayer();
        await _sfxPlayer!.play(AssetSource('sounds/quiz_correct.wav'), volume: 0.9);
      } catch (_) {}
    }
  }

  Future<void> playWrong() async {
    if (!_soundEnabled) return;
    try {
      final player = _getSfxPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/quiz_wrong.wav'), volume: 0.85);
    } catch (_) {
      try {
        _sfxPlayer = AudioPlayer();
        await _sfxPlayer!.play(AssetSource('sounds/quiz_wrong.wav'), volume: 0.85);
      } catch (_) {}
    }
  }

  /// Pièces qui sortent du compte : joué sur son propre lecteur pour ne pas
  /// couper le son « mauvaise réponse ».
  Future<void> playMoneyLoss() async {
    if (!_soundEnabled) return;
    try {
      _pertePlayer ??= AudioPlayer();
      await _pertePlayer!.stop();
      await _pertePlayer!.play(AssetSource('sounds/quiz_money_loss.wav'), volume: 0.9);
    } catch (_) {}
  }

  Future<void> playCoin() async {
    if (!_soundEnabled) return;
    try {
      final player = _getSfxPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/quiz_coin.wav'), volume: 0.85);
    } catch (_) {
      try {
        _sfxPlayer = AudioPlayer();
        await _sfxPlayer!.play(AssetSource('sounds/quiz_coin.wav'), volume: 0.85);
      } catch (_) {}
    }
  }

  Future<void> playVictory() async {
    if (!_soundEnabled) return;
    try {
      final player = _getSfxPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/quiz_victory.wav'), volume: 0.9);
    } catch (_) {
      try {
        _sfxPlayer = AudioPlayer();
        await _sfxPlayer!.play(AssetSource('sounds/quiz_victory.wav'), volume: 0.9);
      } catch (_) {}
    }
  }

  /// Effet sonore d'arrosage / asperseur maraîcher
  Future<void> playArrosage() async {
    if (!_soundEnabled) return;
    try {
      final player = _getSfxPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/quiz_irrigation_spray.wav'), volume: 0.9);
    } catch (_) {
      try {
        _sfxPlayer = AudioPlayer();
        await _sfxPlayer!.play(AssetSource('sounds/quiz_irrigation_spray.wav'), volume: 0.9);
      } catch (_) {}
    }
  }

  /// Effet sonore de sécateur / récolte / taille
  Future<void> playSecateur() async {
    if (!_soundEnabled) return;
    try {
      final player = _getSfxPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/quiz_secateur_cut.wav'), volume: 0.85);
    } catch (_) {
      try {
        _sfxPlayer = AudioPlayer();
        await _sfxPlayer!.play(AssetSource('sounds/quiz_secateur_cut.wav'), volume: 0.85);
      } catch (_) {}
    }
  }

  /// Lance automatiquement l'ambiance sonore caractéristique de chaque filière agricole
  Future<void> playFiliereBgm(FiliereType filiere) async {
    final bool estFiliereDynamique =
        (filiere == FiliereType.maraichage || filiere == FiliereType.vivrier);
    final bool memeAmbiance = _filiereActive == filiere &&
        (estFiliereDynamique
            ? _ambianceDynamicActive
            : _bgmPlayer?.state == PlayerState.playing);
    _filiereActive = filiere;
    _estSurEcranJeu = true;
    if (!_musicEnabled) {
      await stopBgm();
      return;
    }
    if (memeAmbiance) return;

    await stopBgm();

    if (filiere == FiliereType.maraichage) {
      await _demarrerAmbianceMaraichage();
      return;
    }
    if (filiere == FiliereType.vivrier) {
      await _demarrerAmbianceVivrier();
      return;
    }

    String path;
    switch (filiere) {
      case FiliereType.medicinales:
        // Plantes médicinales & aromatiques : marimba feutrée, sérénité de sous-bois
        path = 'sounds/quiz_jungle_marimba_loop.mp3';
        break;
      case FiliereType.perennes:
      default:
        // Pérennes & rente : nature équatoriale profonde et fleuves
        path = 'sounds/quiz_jungle_river_birds_loop.mp3';
        break;
    }

    await playBgm(assetPath: path);
  }

  /// Rétablit l'ambiance sonore habituelle (nature/rivière relaxante)
  /// lorsqu'on quitte une filière pour revenir à l'écran des Projets Agricoles (Hub).
  Future<void> revenirSonHabituel() async {
    _filiereActive = null;
    _estSurEcranJeu = true;
    if (!_musicEnabled) {
      await stopBgm();
      return;
    }
    await _arreterAmbianceFiliere();
    await playBgm();
  }

  Future<void> _demarrerAmbianceMaraichage() async {
    _ambianceDynamicActive = true;
    final int generation = ++_generationAmbiance;
    final beds = [
      _bedsMaraichageForet[_random.nextInt(_bedsMaraichageForet.length)],
      _bedsMaraichageRuisseau[_random.nextInt(_bedsMaraichageRuisseau.length)],
    ];

    for (int i = 0; i < _ambianceBeds.length; i++) {
      if (generation != _generationAmbiance) return;
      final player = _ambianceBeds[i];
      try {
        await player.stop();
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(i == 0 ? 0.19 : 0.16);
        await player.play(AssetSource(beds[i]));
      } catch (_) {}
    }

    _programmerClipAmbiance(generation, FiliereType.maraichage, premierDelai: true);
  }

  Future<void> _demarrerAmbianceVivrier() async {
    _ambianceDynamicActive = true;
    final int generation = ++_generationAmbiance;
    final beds = [
      _bedsVivrierChamps[_random.nextInt(_bedsVivrierChamps.length)],
      _bedsVivrierMare[_random.nextInt(_bedsVivrierMare.length)],
    ];

    for (int i = 0; i < _ambianceBeds.length; i++) {
      if (generation != _generationAmbiance) return;
      final player = _ambianceBeds[i];
      try {
        await player.stop();
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(i == 0 ? 0.20 : 0.18);
        await player.play(AssetSource(beds[i]));
      } catch (_) {}
    }

    _programmerClipAmbiance(generation, FiliereType.vivrier, premierDelai: true);
  }

  void _programmerClipAmbiance(
    int generation,
    FiliereType filiere, {
    bool premierDelai = false,
  }) {
    if (generation != _generationAmbiance ||
        !_ambianceDynamicActive ||
        !_musicEnabled) {
      return;
    }

    final int delaiSecondes = premierDelai
        ? 2 + _random.nextInt(3)
        : (filiere == FiliereType.vivrier
            ? 3 + _random.nextInt(6)
            : 4 + _random.nextInt(8));
    _timerAmbiance = Timer(
      Duration(seconds: delaiSecondes),
      () => _jouerClipAmbiance(generation, filiere),
    );
  }

  Future<void> _jouerClipAmbiance(int generation, FiliereType filiere) async {
    if (generation != _generationAmbiance ||
        !_ambianceDynamicActive ||
        !_musicEnabled) {
      return;
    }

    final clips = (filiere == FiliereType.vivrier)
        ? _clipsVivrier
        : _clipsMaraichage;

    var choix = clips[_random.nextInt(clips.length)];
    if (clips.length > 1 && choix.assetPath == _dernierClipAmbiance) {
      choix = clips[
        (clips.indexOf(choix) + 1 + _random.nextInt(clips.length - 1)) %
            clips.length
      ];
    }
    _dernierClipAmbiance = choix.assetPath;

    final player = _ambianceClips[
      _indexLecteurAmbiance++ % _ambianceClips.length
    ];
    try {
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(choix.volume * (0.85 + _random.nextDouble() * 0.30));
      await player.play(AssetSource(choix.assetPath));
    } catch (_) {}

    // Lance le clip suivant dès que celui-ci est réellement terminé. Un délai
    // fixe entre les clips créait un blanc audible dans l'ambiance.
    _attendreFinClipEtEnchainer(player, generation, filiere);
  }

  Future<void> _attendreFinClipEtEnchainer(
    AudioPlayer player,
    int generation,
    FiliereType filiere,
  ) async {
    try {
      await player.onPlayerComplete.first;
    } catch (_) {
      return;
    }
    if (generation == _generationAmbiance &&
        _ambianceDynamicActive &&
        _musicEnabled) {
      _jouerClipAmbiance(generation, filiere);
    }
  }

  Future<void> _arreterAmbianceFiliere() async {
    _generationAmbiance++;
    _timerAmbiance?.cancel();
    _timerAmbiance = null;
    _ambianceDynamicActive = false;
    for (final player in [..._ambianceBeds, ..._ambianceClips]) {
      try {
        await player.stop();
      } catch (_) {}
    }
  }

  Future<void> playClick() async => playTick();

  Future<void> playCountdownBeep({double volume = 0.5}) async =>
      playTick(volume: volume);

  /// Coupe immédiatement tous les sons en cours (sans détruire les lecteurs)
  void stopAll() {
    stopBgm();
    try {
      _tickPlayer?.stop();
      _sfxPlayer?.stop();
      _pertePlayer?.stop();
    } catch (_) {}
  }

  /// Vibrations haptiques respectant le choix de l'utilisateur
  void vibrateLight() {
    if (_hapticsEnabled) {
      try {
        HapticFeedback.lightImpact();
      } catch (_) {}
    }
  }

  void vibrateMedium() {
    if (_hapticsEnabled) {
      try {
        HapticFeedback.mediumImpact();
      } catch (_) {}
    }
  }

  void vibrateHeavy() {
    if (_hapticsEnabled) {
      try {
        HapticFeedback.heavyImpact();
      } catch (_) {}
    }
  }

  void vibrateError() {
    if (_hapticsEnabled) {
      try {
        HapticFeedback.vibrate();
      } catch (_) {}
    }
  }
}

class _ClipAmbiance {
  final String assetPath;
  final double volume;

  const _ClipAmbiance(this.assetPath, this.volume);
}
