import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' show ListenMode;
import 'package:vowl/core/utils/audio_recording_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_compare_recorder.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';

export 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart'
    show ShadowMatchEvaluation;

/// DI-safe voice, TTS-rate, and recording-comparison controller for Accent Shadowing.
class AccentShadowingVoiceController {
  final SpeechService? _speechOverride;
  final AudioRecordingService? _recorderOverride;
  final SoundService? _soundOverride;
  final HapticService? _hapticOverride;

  late final AccentShadowingCompareRecorder _compare;

  final ValueNotifier<bool> isListening = ValueNotifier(false);
  final ValueNotifier<String> spokenText = ValueNotifier('');
  final ValueNotifier<Set<int>> matchedWordIndices = ValueNotifier(const {});
  final ValueNotifier<double> fluencyScore = ValueNotifier(0.0);
  final ValueNotifier<String> paceLabel = ValueNotifier('Ready');
  final ValueNotifier<bool> isQuietCompareMode = ValueNotifier(false);
  final ValueNotifier<bool> isHeadphoneMode = ValueNotifier(false);

  DateTime? _sessionStartTime;
  DateTime? _firstSpeechTime;
  int _listenToken = 0;
  int _handoffToken = 0;
  bool _isDisposed = false;
  bool _busySttAction = false;

  AccentShadowingVoiceController({
    SpeechService? speechService,
    AudioRecordingService? audioRecorder,
    SoundService? soundService,
    HapticService? hapticService,
  }) : _speechOverride = speechService,
       _recorderOverride = audioRecorder,
       _soundOverride = soundService,
       _hapticOverride = hapticService {
    _compare = AccentShadowingCompareRecorder(
      recorderGetter: () => _recorder,
      soundGetter: () => _sound,
      onSelectionHaptic: selectionHaptic,
    );
  }

  ValueNotifier<bool> get isRecording => _compare.isRecording;
  ValueNotifier<bool> get hasRecording => _compare.hasRecording;
  ValueNotifier<bool> get isPlayingBack => _compare.isPlayingBack;
  ValueNotifier<String> get playingLabel => _compare.playingLabel;
  ValueNotifier<double> get soundLevel => _compare.soundLevel;
  ValueNotifier<String?> get statusMessage => _compare.statusMessage;

  static double toCalibratedTtsRate(double multiplier) =>
      AccentShadowingEvaluator.toCalibratedTtsRate(multiplier);

  static String toSpacedFlatText(String targetPhrase) =>
      AccentShadowingEvaluator.toSpacedFlatText(targetPhrase);

  static ShadowMatchEvaluation evaluateTranscript({
    required String transcript,
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    double passThreshold = 0.72,
    Duration? elapsed,
    int? targetWpm,
    bool enforcePace = false,
  }) => AccentShadowingEvaluator.evaluateTranscript(
    transcript: transcript,
    targetWords: targetWords,
    acceptedVariants: acceptedVariants,
    passThreshold: passThreshold,
    elapsed: elapsed,
    targetWpm: targetWpm,
    enforcePace: enforcePace,
  );

  SpeechService? get _speech {
    if (_speechOverride != null) return _speechOverride;
    return di.sl.isRegistered<SpeechService>() ? di.sl<SpeechService>() : null;
  }

  AudioRecordingService? get _recorder {
    if (_recorderOverride != null) return _recorderOverride;
    return di.sl.isRegistered<AudioRecordingService>()
        ? di.sl<AudioRecordingService>()
        : null;
  }

  SoundService? get _sound {
    if (_soundOverride != null) return _soundOverride;
    return di.sl.isRegistered<SoundService>() ? di.sl<SoundService>() : null;
  }

  HapticService? get _haptic {
    if (_hapticOverride != null) return _hapticOverride;
    return di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  }

  void selectionHaptic() {
    try {
      _haptic?.selection();
    } catch (_) {}
  }

  void successHaptic() {
    try {
      _haptic?.success();
    } catch (_) {}
  }

  void errorHaptic() {
    try {
      _haptic?.error();
    } catch (_) {}
  }

  Future<void> playTts({
    required String text,
    double speedMultiplier = 1.0,
    String label = 'native',
  }) => _compare.playTts(
    text: text,
    speedMultiplier: speedMultiplier,
    label: label,
    stopListening: stopListening,
  );

  Future<void> stopAllAudio() async {
    _listenToken++;
    _handoffToken++;
    _compare.stopPlaybackToken();
    try {
      await _sound?.stopTts();
      await _sound?.stopAudio();
    } catch (_) {}
    await stopListening();
    await _compare.stopRecordingIfActive();
  }

  void resetForNewPrompt() {
    if (_isDisposed) return;
    _listenToken++;
    _handoffToken++;
    _firstSpeechTime = null;
    _compare.reset();
    isListening.value = false;
    spokenText.value = '';
    matchedWordIndices.value = const {};
    fluencyScore.value = 0.0;
    paceLabel.value = 'Ready';
  }

  /// 1-tap auto-handoff: plays native cue then immediately opens the mic
  /// (or starts mic simultaneously when [isHeadphoneMode] is enabled).
  Future<void> playThenShadow({
    required String text,
    required double speedMultiplier,
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    double passThreshold = 0.72,
    int? targetWpm,
    bool enforcePace = false,
    required VoidCallback onPassed,
    VoidCallback? onStoppedWithoutPass,
  }) async {
    if (_isDisposed) return;
    if (isHeadphoneMode.value) {
      unawaited(
        startLiveShadowing(
          targetWords: targetWords,
          acceptedVariants: acceptedVariants,
          passThreshold: passThreshold,
          targetWpm: targetWpm,
          enforcePace: enforcePace,
          allowSimultaneousAudio: true,
          onPassed: onPassed,
          onStoppedWithoutPass: onStoppedWithoutPass,
        ),
      );
      await _compare.playTts(
        text: text,
        speedMultiplier: speedMultiplier,
        label: 'native',
        stopListening: () async {},
      );
      return;
    }

    final handoff = ++_handoffToken;
    await playTts(
      text: text,
      speedMultiplier: speedMultiplier,
      label: 'native',
    );
    if (_isDisposed || handoff != _handoffToken) return;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (_isDisposed || handoff != _handoffToken) return;
    await startLiveShadowing(
      targetWords: targetWords,
      acceptedVariants: acceptedVariants,
      passThreshold: passThreshold,
      targetWpm: targetWpm,
      enforcePace: enforcePace,
      onPassed: onPassed,
      onStoppedWithoutPass: onStoppedWithoutPass,
    );
  }

  Future<void> startLiveShadowing({
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    double passThreshold = 0.72,
    int? targetWpm,
    bool enforcePace = false,
    bool allowSimultaneousAudio = false,
    required VoidCallback onPassed,
    VoidCallback? onStoppedWithoutPass,
  }) async {
    if (_isDisposed || _busySttAction || isListening.value) return;
    _busySttAction = true;

    final speech = _speech;
    if (speech == null) {
      _busySttAction = false;
      statusMessage.value =
          'Live speech recognizer is unavailable here — switch to Compare Voice.';
      isQuietCompareMode.value = true;
      return;
    }

    final token = ++_listenToken;
    bool passed = false;

    try {
      if (!allowSimultaneousAudio) {
        await _sound?.stopTts();
        await _sound?.stopAudio();
      }
      await _compare.stopRecordingIfActive();

      if (_isDisposed || token != _listenToken) return;

      selectionHaptic();
      spokenText.value = '';
      matchedWordIndices.value = const {};
      fluencyScore.value = 0.0;
      statusMessage.value = null;
      paceLabel.value = 'Listening';
      _firstSpeechTime = null;
      _sessionStartTime = DateTime.now();
      isListening.value = true;

      await speech.listen(
        listenMode: ListenMode.dictation,
        onSoundLevelChange: (level) {
          if (_isDisposed || token != _listenToken) return;
          soundLevel.value = defaultTargetPlatform == TargetPlatform.iOS
              ? ((level + 50) / 50.0).clamp(0.0, 1.0)
              : ((level + 2) / 12.0).clamp(0.0, 1.0);
        },
        onResult: (candidates, isFinal) {
          if (_isDisposed || token != _listenToken || passed) return;
          if (candidates.isEmpty) return;

          final now = DateTime.now();
          if (_firstSpeechTime == null &&
              candidates.any((c) => c.trim().isNotEmpty)) {
            _firstSpeechTime = now;
          }
          final anchorTime = _firstSpeechTime ?? _sessionStartTime;
          final elapsed = anchorTime != null
              ? now.difference(anchorTime)
              : null;

          final (:text, :eval) = AccentShadowingEvaluator.evaluateCandidates(
            candidates: candidates,
            targetWords: targetWords,
            acceptedVariants: acceptedVariants,
            passThreshold: passThreshold,
            elapsed: elapsed,
            targetWpm: targetWpm,
            enforcePace: enforcePace,
          );

          spokenText.value = text;
          matchedWordIndices.value = eval.matchedIndices;
          fluencyScore.value = eval.fluency;
          paceLabel.value = eval.paceLabel;

          if (eval.isPass) {
            passed = true;
            isListening.value = false;
            soundLevel.value = 0.0;
            speech.stop();
            successHaptic();
            if (eval.isChoppy && targetWpm != null) {
              statusMessage.value =
                  'Cleared! Next time link smoothly near $targetWpm WPM.';
            }
            onPassed();
          } else if (enforcePace && eval.isChoppy && targetWpm != null) {
            final minWpm = (targetWpm * 0.68).round();
            statusMessage.value =
                'Words right, rhythm choppy (${eval.wpm} WPM) — link smoothly at $minWpm+ WPM!';
          }
        },
        onDone: () {
          if (_isDisposed || token != _listenToken) return;
          isListening.value = false;
          soundLevel.value = 0.0;
          if (!passed) {
            statusMessage.value = spokenText.value.trim().isEmpty
                ? 'No speech heard yet. Tap the mic and speak clearly, or use Compare Voice.'
                : 'Good try! Match the highlighted words at a smooth pace.';
            onStoppedWithoutPass?.call();
          }
        },
      );
    } catch (_) {
      if (!_isDisposed && token == _listenToken) {
        isListening.value = false;
        statusMessage.value =
            'Microphone unavailable — use Compare Voice below.';
        isQuietCompareMode.value = true;
      }
    } finally {
      _busySttAction = false;
    }
  }

  Future<void> stopListening() async {
    _listenToken++;
    if (!_isDisposed) {
      isListening.value = false;
      soundLevel.value = 0.0;
    }
    try {
      final speech = _speech;
      if (speech != null && speech.isListening) {
        await speech.cancel();
      }
    } catch (_) {}
  }

  Future<void> startRecordingForCompare() =>
      _compare.startRecording(stopListening: stopListening);

  Future<void> stopRecordingForCompare() => _compare.stopRecording();

  Future<void> playComparison({
    required String targetText,
    double speedMultiplier = 1.0,
  }) => _compare.playComparison(
    targetText: targetText,
    speedMultiplier: speedMultiplier,
  );

  void toggleCompareMode(bool value) {
    if (_isDisposed) return;
    _handoffToken++;
    stopListening();
    _compare.stopRecordingIfActive();
    isQuietCompareMode.value = value;
    statusMessage.value = null;
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _listenToken++;
    _handoffToken++;
    try {
      if (_speech?.isListening ?? false) _speech?.cancel();
    } catch (_) {}
    try {
      _sound?.stopTts();
      _sound?.stopAudio();
    } catch (_) {}
    _compare.dispose();
    isListening.dispose();
    spokenText.dispose();
    matchedWordIndices.dispose();
    fluencyScore.dispose();
    paceLabel.dispose();
    isQuietCompareMode.dispose();
    isHeadphoneMode.dispose();
  }
}
