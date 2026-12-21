import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/audio_recording_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Abstract contract defining standard audio effects and Text-to-Speech triggers.
///
/// Decouples audio player configurations from the application features, satisfying DIP.
abstract class SoundService {
  /// Factory mapping constructor supporting seamless backwards compatibility for callers.
  factory SoundService(TtsService ttsService) = SoundServiceImpl;

  /// Gets if the sound system is currently muted by user preferences.
  bool get isMuted;

  /// Sets the system mute state toggled by user configuration settings.
  void setMuted(bool muted);

  /// Whether game-specific celebratory sounds are enabled.
  bool get isGameSoundsEnabled;

  /// Sets whether game-specific sounds are enabled.
  void setGameSoundsEnabled(bool enabled);

  /// Releases audio players, resources, and event listeners.
  Future<void> dispose();

  /// Plays success audio feedback with dynamic harmonic step according to [comboStep].
  ///
  /// - Step 0 (default / omitted): Automatically advances within the active 3-question level (1 -> 2 -> 3)
  /// - Step 1: Base C5 marimba chime (sounds/correct_1.mp3)
  /// - Step 2: Ascending E5 major third bell (sounds/correct_2.mp3)
  /// - Step 3: Peak G5 fifth chime (sounds/correct_3.mp3)
  /// - Step 4+: High octave C6 frenzy arpeggio (sounds/correct_frenzy.mp3)
  Future<void> playCorrect({int comboStep = 0});

  /// Resets the internal question combo counter.
  void resetCombo();

  /// Plays standard error/fail audio feedback effect.
  Future<void> playWrong();

  /// Plays gentle, non-punitive error feedback (soft wood clunk).
  Future<void> playSoftWrong();

  /// Plays general item clicking blip sound.
  Future<void> playClick();

  /// Plays hint retrieval blip sound.
  Future<void> playHint();

  /// Plays subtle greeting feedback for Mascot reactions.
  Future<void> playMascotInteraction();

  /// Plays level completion victory audio overlay.
  Future<void> playLevelComplete();

  /// Plays warm celebratory fanfare when daily streak mission is secured.
  Future<void> playStreakFlameIgnite();

  /// Plays fluid rolling coin cascade sound synced with victory and reward animations.
  Future<void> playCoinTally({int count = 10});

  /// Plays celebratory victory chime layered with coin cascade on reward claim.
  Future<void> playRewardClaimed({bool isPodium = false});

  /// Plays metallic blade clash when an Arena 1v1 duel opponent is matched.
  Future<void> playArenaMatchFound();

  /// Plays tense 3-2-1 tick-tick-ding countdown for duel starts.
  Future<void> playArenaCountdown();

  /// Plays energetic duel-open Go chime when Question 1 goes live.
  Future<void> playArenaStartGo();

  /// Plays triumphant spark chime when securing First Blood in a duel.
  Future<void> playArenaFirstBlood();

  /// Plays subtle urgent chrono tick for final duel countdown seconds.
  Future<void> playArenaTick();

  /// Plays crisp modern crystal coin sparkle sound for single coin awards.
  Future<void> playCoinSparkle();

  /// Pre-extracts and warms all 1v1 Arena SFX assets for zero-lag low-end playback.
  Future<void> precacheArenaSounds();

  /// Plays heroic brass victory fanfare for Arena 1v1 wins.
  Future<void> playArenaVictory();

  /// Plays gentle, non-punitive minor consolation sting for Arena 1v1 losses.
  Future<void> playArenaDefeat();

  /// Plays comforting, non-punitive defeat audio when user runs out of lives in a game.
  Future<void> playGameOver();

  /// Plays soft tactile pop when selecting an egg challenge bubble or rune.
  Future<void> playEggTapPop();

  /// Plays crisp glass-spark zap when spotting a glitch word in Round 2.
  Future<void> playEggGlitchZap();

  /// Plays progressive eggshell crack audio for crack stage `1`, `2`, or `3`.
  Future<void> playEggCrack(int stage);

  /// Plays 1.4s anticipatory shell wobble swell before egg bursts open.
  Future<void> playEggHatchBuildup();

  /// Plays celebratory shell pop + major-9th bell reveal when egg hatches.
  Future<void> playEggHatchBurst();

  /// Pre-extracts and warms all egg challenge & hatch SFX assets for zero-lag
  /// playback on low-end devices. Safe to call multiple times (idempotent).
  Future<void> precacheEggSounds();

  /// Downloads and streams sound assets from internet endpoints.
  Future<void> playUrl(String url);

  /// Plays a local audio file from the device storage.
  Future<void> playFile(String filePath);

  /// Triggers synthesized speech generation using Text-to-Speech.
  Future<void> playTts(
    String text, {
    double speed = 0.4,
    String? locale,
    List<int>? pauseMarkers,
  });

  /// Speaks text with comparative dual-speed pronunciation (normal then slow).
  Future<void> playTtsComparison(
    String text, {
    double normalRate = 0.8,
    double slowRate = 0.32,
  });

  /// Aborts all active synthesized speech playback.
  Future<void> stopTts();

  /// Stops any currently playing audio track.
  Future<void> stopAudio();
}

/// Concrete implementation of [SoundService] utilizing `audioplayers` SDK.
class SoundServiceImpl implements SoundService {
  final TtsService _ttsService;

  /// Primary player for gameplay sounds (correct, wrong, hint, click)
  final AudioPlayer _player = AudioPlayer();

  /// Secondary player for overlay sounds (level complete, flame) that shouldn't cut off primary
  final AudioPlayer _overlayPlayer = AudioPlayer();

  bool _isMuted = false;
  bool _isGameSoundsEnabled = true;

  late final Future<void> _initFuture;
  Future<void>? _eggPrecacheFuture;
  Future<void>? _arenaPrecacheFuture;

  // Compile-time static const paths to prevent magic string typo configurations
  static const String assetCorrect = 'sounds/correct.mp3';
  static const String assetCorrect1 = 'sounds/correct_1.mp3';
  static const String assetCorrect2 = 'sounds/correct_2.mp3';
  static const String assetCorrect3 = 'sounds/correct_3.mp3';
  static const String assetCorrectFrenzy = 'sounds/correct_frenzy.mp3';
  static const String assetWrong = 'sounds/wrong.mp3';
  static const String assetHint = 'sounds/hint.mp3';
  static const String assetLevelCompleted = 'sounds/level_completed.mp3';
  static const String assetFlame = 'sounds/flame.mp3';
  static const String assetCoin = 'sounds/coin.mp3';
  static const String assetCoinCascade = 'sounds/coin_cascade.mp3';
  static const String assetCoinSparkle = 'sounds/coin_sparkle.wav';
  static const String assetArenaClash = 'sounds/arena_clash.mp3';
  static const String assetArenaCountdown = 'sounds/arena_countdown.mp3';
  static const String assetArenaStartGo = 'sounds/arena_start_go.wav';
  static const String assetArenaFirstBlood = 'sounds/arena_first_blood.wav';
  static const String assetArenaTick = 'sounds/arena_tick.wav';
  static const String assetArenaVictory = 'sounds/arena_victory.mp3';
  static const String assetArenaDefeat = 'sounds/arena_defeat.mp3';
  static const String assetGameOver = 'sounds/game_over.mp3';
  static const String assetEggTapPop = 'sounds/egg_tap_pop.wav';
  static const String assetEggGlitchZap = 'sounds/egg_glitch_zap.wav';
  static const String assetEggCrack1 = 'sounds/egg_crack_1.wav';
  static const String assetEggCrack2 = 'sounds/egg_crack_2.wav';
  static const String assetEggCrack3 = 'sounds/egg_crack_3.wav';
  static const String assetEggHatchBuildup = 'sounds/egg_hatch_buildup.wav';
  static const String assetEggHatchBurst = 'sounds/egg_hatch_burst.wav';

  static const String _prefsKeySoundEnabled = 'sound_enabled';
  static const String _prefsKeyGameSoundsEnabled = 'game_sounds_enabled';

  DateTime? _lastCorrectPlayTime;
  int _lastComboStep = 0;
  int _autoComboStep = 0;
  DateTime? _lastWrongPlayTime;

  void _logError(String message, {Object? error}) {
    if (di.sl.isRegistered<AppLogger>()) {
      di.sl<AppLogger>().error(message, error: error);
    }
  }

  SoundServiceImpl(this._ttsService) {
    _initFuture = _init();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isMuted = !(prefs.getBool(_prefsKeySoundEnabled) ?? true);
      _isGameSoundsEnabled = prefs.getBool(_prefsKeyGameSoundsEnabled) ?? true;
    } catch (e) {
      _logError('SoundService: SharedPreferences loading error', error: e);
    }
    await _configureLowEndAudioContext(_player);
    await _configureLowEndAudioContext(_overlayPlayer);
  }

  Future<void> _configureLowEndAudioContext(AudioPlayer player) async {
    try {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
    } catch (_) {}
  }

  @override
  Future<void> precacheEggSounds() =>
      _eggPrecacheFuture ??= _loadAssetsSafe(const [
        assetEggTapPop,
        assetEggGlitchZap,
        assetEggCrack1,
        assetEggCrack2,
        assetEggCrack3,
        assetEggHatchBuildup,
        assetEggHatchBurst,
      ]);

  @override
  Future<void> precacheArenaSounds() =>
      _arenaPrecacheFuture ??= _loadAssetsSafe(const [
        assetArenaClash,
        assetArenaCountdown,
        assetArenaStartGo,
        assetArenaFirstBlood,
        assetArenaTick,
        assetArenaVictory,
        assetArenaDefeat,
        assetCoinSparkle,
      ]);

  Future<void> _loadAssetsSafe(List<String> assets) async {
    try {
      await AudioCache.instance.loadAll(assets);
    } catch (_) {}
  }

  @override
  bool get isMuted => _isMuted;

  @override
  bool get isGameSoundsEnabled => _isGameSoundsEnabled;

  @override
  void setMuted(bool muted) {
    _isMuted = muted;
    if (muted) {
      unawaited(stopAudio());
      unawaited(stopTts());
    }
    unawaited(_persistMuted(muted));
  }

  @override
  void setGameSoundsEnabled(bool enabled) {
    _isGameSoundsEnabled = enabled;
    if (!enabled) {
      unawaited(stopAudio());
    }
    unawaited(_persistGameSoundsEnabled(enabled));
  }

  Future<void> _persistMuted(bool muted) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKeySoundEnabled, !muted);
    } catch (e) {
      _logError('SoundService: Failed to persist mute preference', error: e);
    }
  }

  Future<void> _persistGameSoundsEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKeyGameSoundsEnabled, enabled);
    } catch (e) {
      _logError(
        'SoundService: Failed to persist game sounds preference',
        error: e,
      );
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (e) {
      _logError('SoundService: Error disposing primary AudioPlayer', error: e);
    }
    try {
      await _overlayPlayer.dispose();
    } catch (e) {
      _logError('SoundService: Error disposing overlay AudioPlayer', error: e);
    }
  }

  @override
  void resetCombo() {
    _autoComboStep = 0;
    _lastComboStep = 0;
  }

  @override
  Future<void> playCorrect({int comboStep = 0}) async {
    await _initFuture;
    if (_isMuted) return;

    final int resolvedStep;
    if (comboStep <= 0) {
      _autoComboStep = (_autoComboStep % 3) + 1;
      resolvedStep = _autoComboStep;
    } else {
      resolvedStep = comboStep;
      if (comboStep <= 3) {
        _autoComboStep = comboStep;
      }
    }

    final now = DateTime.now();
    // Debounce duplicate triggers within 250ms (e.g. UI mixin + BLoC double trigger):
    // If a request arrives within 250ms of an active playback:
    // - If it has a lower or equal resolvedStep, skip it to prevent cutting off the active chord
    if (_lastCorrectPlayTime != null &&
        now.difference(_lastCorrectPlayTime!).inMilliseconds < 250) {
      if (resolvedStep <= _lastComboStep) {
        return;
      }
    }
    _lastCorrectPlayTime = now;
    _lastComboStep = resolvedStep;

    try {
      await _player.stop();

      // Audio ducking: if TTS is speaking, drop SFX volume to preserve voice clarity
      final double effectiveVolume = _ttsService.isSpeaking ? 0.35 : 0.85;
      await _player.setVolume(effectiveVolume);

      // Select dedicated harmonic audio asset (zero runtime pitch shift required, 100% device safe)
      final String assetToPlay;
      if (resolvedStep <= 1) {
        assetToPlay = assetCorrect1;
      } else if (resolvedStep == 2) {
        assetToPlay = assetCorrect2;
      } else if (resolvedStep == 3) {
        assetToPlay = assetCorrect3;
      } else {
        assetToPlay = assetCorrectFrenzy;
      }

      await _player.play(AssetSource(assetToPlay));
    } catch (e) {
      _logError(
        'SoundService: Error playing sound (correct); falling back to base',
        error: e,
      );
      try {
        await _player.play(AssetSource(assetCorrect));
      } catch (_) {}
    }
  }

  @override
  Future<void> playWrong() async {
    resetCombo();
    await _initFuture;
    if (_isMuted) return;

    final now = DateTime.now();
    // Debounce duplicate wrong answer triggers within 250ms
    if (_lastWrongPlayTime != null &&
        now.difference(_lastWrongPlayTime!).inMilliseconds < 250) {
      return;
    }
    _lastWrongPlayTime = now;

    try {
      await _player.stop();
      await _player.setPlaybackRate(1.0);

      final double effectiveVolume = _ttsService.isSpeaking ? 0.35 : 0.85;
      await _player.setVolume(effectiveVolume);

      await _player.play(AssetSource(assetWrong));
    } catch (e) {
      _logError('SoundService: Error playing sound (wrong)', error: e);
    }
  }

  @override
  Future<void> playSoftWrong() async {
    await playWrong();
  }

  @override
  Future<void> playClick() async {
    // Intentionally left empty.
    // We rely on HapticService for UI tap feedback rather than audio clicks
    // to prevent the app from becoming noisy and annoying.
  }

  @override
  Future<void> playHint() async {
    await _initFuture;
    if (_isMuted) return;
    try {
      await _player.stop();
      await _player.setPlaybackRate(1.0);
      await _player.play(AssetSource(assetHint));
    } catch (e) {
      _logError('SoundService: Error playing sound (hint)', error: e);
    }
  }

  @override
  Future<void> playMascotInteraction() async {
    await playHint();
  }

  @override
  Future<void> playLevelComplete() async {
    resetCombo();
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _overlayPlayer.stop();
      await _overlayPlayer.setPlaybackRate(1.0);
      await _overlayPlayer.play(AssetSource(assetLevelCompleted));
    } catch (e) {
      _logError(
        'SoundService: Error playing sound (level_completed); using fallback',
        error: e,
      );
      await playCorrect();
    }
  }

  @override
  Future<void> playStreakFlameIgnite() async {
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _overlayPlayer.stop();
      await _overlayPlayer.setPlaybackRate(1.0);
      await _overlayPlayer.play(AssetSource(assetFlame));
    } catch (e) {
      _logError(
        'SoundService: Error playing flame sound; using fallback',
        error: e,
      );
      await playLevelComplete();
    }
  }

  @override
  Future<void> playCoinTally({int count = 10}) async {
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _player.stop();
      await _player.play(AssetSource(assetCoinCascade), volume: 0.75);
    } catch (e) {
      _logError(
        'SoundService: Error playing coin cascade sound; using fallback',
        error: e,
      );
      try {
        await _player.play(AssetSource(assetCoin), volume: 0.7);
      } catch (_) {}
    }
  }

  @override
  Future<void> playArenaMatchFound() async {
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _overlayPlayer.stop();
      await _overlayPlayer.play(AssetSource(assetArenaClash), volume: 0.85);
    } catch (e) {
      _logError('SoundService: Error playing arena clash', error: e);
    }
  }

  @override
  Future<void> playArenaCountdown() async {
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _player.stop();
      await _player.play(AssetSource(assetArenaCountdown), volume: 0.8);
    } catch (e) {
      _logError('SoundService: Error playing arena countdown', error: e);
    }
  }

  @override
  Future<void> playArenaVictory() async {
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _overlayPlayer.stop();
      await _overlayPlayer.play(AssetSource(assetArenaVictory), volume: 0.9);
    } catch (e) {
      _logError('SoundService: Error playing arena victory', error: e);
      await playLevelComplete();
    }
  }

  @override
  Future<void> playArenaDefeat() async {
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _overlayPlayer.stop();
      await _overlayPlayer.play(AssetSource(assetArenaDefeat), volume: 0.75);
    } catch (e) {
      _logError('SoundService: Error playing arena defeat', error: e);
    }
  }

  @override
  Future<void> playGameOver() async {
    resetCombo();
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    try {
      await _overlayPlayer.stop();
      await _overlayPlayer.setPlaybackRate(1.0);
      await _overlayPlayer.play(AssetSource(assetGameOver), volume: 0.85);
    } catch (e) {
      _logError('SoundService: Error playing game over sound', error: e);
      try {
        await _overlayPlayer.play(AssetSource(assetArenaDefeat), volume: 0.75);
      } catch (_) {}
    }
  }

  Future<void> _playBundledSfx(
    AudioPlayer player,
    String assetPath, {
    bool requireGameSounds = false,
    double volume = 0.85,
    bool duckForTts = false,
  }) async {
    await _initFuture;
    if (_isMuted || (requireGameSounds && !_isGameSoundsEnabled)) return;
    try {
      if (player.state == PlayerState.playing) {
        await player.stop();
      }
      final double effectiveVolume =
          (duckForTts && _ttsService.isSpeaking) ? volume * 0.45 : volume;
      await player.play(AssetSource(assetPath), volume: effectiveVolume);
    } catch (e) {
      _logError('SoundService: Error playing sound ($assetPath)', error: e);
    }
  }

  @override
  Future<void> playEggTapPop() =>
      _playBundledSfx(_player, assetEggTapPop, volume: 0.85, duckForTts: true);

  @override
  Future<void> playEggGlitchZap() => _playBundledSfx(
    _player,
    assetEggGlitchZap,
    volume: 0.85,
    duckForTts: true,
  );

  @override
  Future<void> playEggCrack(int stage) {
    final String asset = switch (stage) {
      <= 1 => assetEggCrack1,
      2 => assetEggCrack2,
      _ => assetEggCrack3,
    };
    return _playBundledSfx(
      _overlayPlayer,
      asset,
      requireGameSounds: true,
      volume: 0.90,
      duckForTts: true,
    );
  }

  @override
  Future<void> playEggHatchBuildup() => _playBundledSfx(
    _overlayPlayer,
    assetEggHatchBuildup,
    requireGameSounds: true,
    volume: 0.90,
  );

  @override
  Future<void> playEggHatchBurst() => _playBundledSfx(
    _overlayPlayer,
    assetEggHatchBurst,
    requireGameSounds: true,
    volume: 0.92,
  );

  @override
  Future<void> playArenaStartGo() async {
    await _initFuture;
    if (_isMuted || !_isGameSoundsEnabled) return;
    // Silence any trailing countdown tick before Question 1 Go chime plays.
    try {
      if (_player.state == PlayerState.playing) {
        await _player.stop();
      }
    } catch (_) {}
    await _playBundledSfx(
      _overlayPlayer,
      assetArenaStartGo,
      requireGameSounds: true,
      volume: 0.90,
    );
  }

  @override
  Future<void> playArenaFirstBlood() => _playBundledSfx(
    _overlayPlayer,
    assetArenaFirstBlood,
    requireGameSounds: true,
    volume: 0.88,
  );

  @override
  Future<void> playArenaTick() => _playBundledSfx(
    _player,
    assetArenaTick,
    requireGameSounds: true,
    volume: 0.72,
  );

  @override
  Future<void> playCoinSparkle() => _playBundledSfx(
    _overlayPlayer,
    assetCoinSparkle,
    requireGameSounds: true,
    volume: 0.85,
  );

  @override
  Future<void> playRewardClaimed({bool isPodium = false}) async {
    await _initFuture;
    if (_isMuted) return;
    unawaited(
      _playBundledSfx(
        _overlayPlayer,
        isPodium ? assetArenaVictory : assetLevelCompleted,
        volume: 0.88,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await _playBundledSfx(
      _player,
      assetCoinCascade,
      volume: 0.78,
    );
  }

  @override
  Future<void> playUrl(String url) async {
    await _initFuture;
    if (_isMuted) return;
    if (di.sl.isRegistered<AudioRecordingService>() &&
        di.sl<AudioRecordingService>().isRecording) {
      return;
    }
    try {
      await _player.stop();
      await _player.play(UrlSource(url));
    } catch (e) {
      _logError('SoundService: Error playing sound (url)', error: e);
    }
  }

  @override
  Future<void> playFile(String filePath) async {
    await _initFuture;
    if (_isMuted) return;
    if (di.sl.isRegistered<AudioRecordingService>() &&
        di.sl<AudioRecordingService>().isRecording) {
      return;
    }
    try {
      await _player.stop();
      await _player.play(DeviceFileSource(filePath));
    } catch (e) {
      _logError('SoundService: Error playing sound (file)', error: e);
    }
  }

  @override
  Future<void> playTts(
    String text, {
    double speed = 0.4,
    String? locale,
    List<int>? pauseMarkers,
  }) async {
    await _initFuture;
    if (_isMuted) return;
    if (di.sl.isRegistered<AudioRecordingService>() &&
        di.sl<AudioRecordingService>().isRecording) {
      return;
    }
    try {
      await _ttsService.speak(
        text,
        rate: TtsVoiceHelper.scaleExplicitRate(speed),
        locale: locale,
        pauseMarkers: pauseMarkers,
      );
    } catch (e) {
      _logError('SoundService: Error playing TTS', error: e);
    }
  }

  @override
  Future<void> playTtsComparison(
    String text, {
    double normalRate = 0.8,
    double slowRate = 0.32,
  }) async {
    await _initFuture;
    if (_isMuted) return;
    if (di.sl.isRegistered<AudioRecordingService>() &&
        di.sl<AudioRecordingService>().isRecording) {
      return;
    }
    try {
      await _ttsService.speakComparison(
        text,
        normalRate: normalRate,
        slowRate: slowRate,
      );
    } catch (e) {
      _logError('SoundService: Error playing TTS comparison', error: e);
    }
  }

  @override
  Future<void> stopTts() async {
    try {
      await _ttsService.stop();
    } catch (e) {
      _logError('SoundService: Error stopping TTS', error: e);
    }
  }

  @override
  Future<void> stopAudio() async {
    try {
      await _player.stop();
      await _overlayPlayer.stop();
    } catch (e) {
      _logError('SoundService: Error stopping audio', error: e);
    }
  }
}
