import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' show ListenMode;
import 'package:vowl/core/utils/audio_recording_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_compare_recorder.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_diagnostics.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';

export 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_diagnostics.dart'
    show AcousticContourSummary;
export 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart'
    show ShadowMatchEvaluation;

/// DI-safe voice, TTS-rate, and recording-comparison controller for Accent Shadowing.
class AccentShadowingVoiceController {
  final SpeechService? _speechOverride;
  final AudioRecordingService? _recorderOverride;
  final SoundService? _soundOverride;
  final HapticService? _hapticOverride;

  late final AccentShadowingCompareRecorder _compare;
  final SpeechEnvelopeTracker _envelope = SpeechEnvelopeTracker();

  final ValueNotifier<bool> isListening = ValueNotifier(false);
  final ValueNotifier<String> spokenText = ValueNotifier('');
  final ValueNotifier<Set<int>> matchedWordIndices = ValueNotifier(const {});
  final ValueNotifier<double> fluencyScore = ValueNotifier(0.0);
  final ValueNotifier<String> paceLabel = ValueNotifier('Ready');
  final ValueNotifier<bool> isQuietCompareMode = ValueNotifier(false);
  final ValueNotifier<bool> isHeadphoneMode = ValueNotifier(false);
  final ValueNotifier<String?> diagnosticTip = ValueNotifier(null);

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
  ValueNotifier<bool> get hasPlayedComparison => _compare.hasPlayedComparison;
  ValueNotifier<bool> get isPlayingBack => _compare.isPlayingBack;
  ValueNotifier<String> get playingLabel => _compare.playingLabel;
  ValueNotifier<double> get soundLevel => _compare.soundLevel;
  ValueNotifier<String?> get statusMessage => _compare.statusMessage;
  ValueNotifier<AcousticContourSummary> get recordedContour =>
      _compare.recordedContour;

  static double toCalibratedTtsRate(double multiplier) =>
      AccentShadowingEvaluator.toCalibratedTtsRate(multiplier);

  static String toSpacedFlatText(String targetPhrase) =>
      AccentShadowingEvaluator.toSpacedFlatText(targetPhrase);

  static ShadowMatchEvaluation evaluateTranscript({
    required String transcript,
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    Set<int> anchorIndices = const {},
    bool requireAnchors = false,
    double passThreshold = 0.72,
    Duration? elapsed,
    int? targetWpm,
    bool enforcePace = false,
    AcousticContourSummary? contour,
  }) => AccentShadowingEvaluator.evaluateTranscript(
    transcript: transcript,
    targetWords: targetWords,
    acceptedVariants: acceptedVariants,
    anchorIndices: anchorIndices,
    requireAnchors: requireAnchors,
    passThreshold: passThreshold,
    elapsed: elapsed,
    targetWpm: targetWpm,
    enforcePace: enforcePace,
    contour: contour,
  );

  T? _svc<T extends Object>(T? override) =>
      override ?? (di.sl.isRegistered<T>() ? di.sl<T>() : null);
  SpeechService? get _speech => _svc(_speechOverride);
  AudioRecordingService? get _recorder => _svc(_recorderOverride);
  SoundService? get _sound => _svc(_soundOverride);
  HapticService? get _haptic => _svc(_hapticOverride);

  void _hapticRun(void Function(HapticService h)? fn) {
    try {
      final h = _haptic;
      if (h != null) fn?.call(h);
    } catch (_) {}
  }

  void selectionHaptic() => _hapticRun((h) => h.selection());
  void successHaptic() => _hapticRun((h) => h.success());
  void errorHaptic() => _hapticRun((h) => h.error());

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
    _envelope.reset();
    _compare.reset();
    isListening.value = false;
    spokenText.value = '';
    matchedWordIndices.value = const {};
    fluencyScore.value = 0.0;
    paceLabel.value = 'Ready';
    diagnosticTip.value = null;
  }

  /// 1-tap auto-handoff: plays native cue then immediately opens the mic
  /// (or starts mic simultaneously when [isHeadphoneMode] is enabled).
  Future<void> playThenShadow({
    required String text,
    required double speedMultiplier,
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    Set<int> anchorIndices = const {},
    bool requireAnchors = false,
    double passThreshold = 0.72,
    int? targetWpm,
    bool enforcePace = false,
    required VoidCallback onPassed,
    VoidCallback? onStoppedWithoutPass,
  }) async {
    if (_isDisposed) return;
    Future<void> beginMic(bool simultaneous) => startLiveShadowing(
      targetWords: targetWords,
      acceptedVariants: acceptedVariants,
      anchorIndices: anchorIndices,
      requireAnchors: requireAnchors,
      passThreshold: passThreshold,
      targetWpm: targetWpm,
      enforcePace: enforcePace,
      allowSimultaneousAudio: simultaneous,
      onPassed: onPassed,
      onStoppedWithoutPass: onStoppedWithoutPass,
    );

    if (isHeadphoneMode.value) {
      unawaited(beginMic(true));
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
    await beginMic(false);
  }

  Future<void> startLiveShadowing({
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    Set<int> anchorIndices = const {},
    bool requireAnchors = false,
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
          'Live speech recognizer is unavailable here — switch to Record & Compare.';
      isQuietCompareMode.value = true;
      return;
    }

    final token = ++_listenToken;
    bool passed = false;

    try {
      if (!allowSimultaneousAudio) {
        _compare.stopSpeakerButtons();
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
      diagnosticTip.value = null;
      paceLabel.value = 'Listening';
      _firstSpeechTime = null;
      _sessionStartTime = DateTime.now();
      _envelope.start();
      isListening.value = true;

      await speech.listen(
        listenMode: ListenMode.dictation,
        onSoundLevelChange: (level) {
          if (_isDisposed || token != _listenToken) return;
          final norm = defaultTargetPlatform == TargetPlatform.iOS
              ? ((level + 50) / 50.0).clamp(0.0, 1.0)
              : ((level + 2) / 12.0).clamp(0.0, 1.0);
          soundLevel.value = norm;
          _envelope.record(norm);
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
            anchorIndices: anchorIndices,
            requireAnchors: requireAnchors,
            passThreshold: passThreshold,
            elapsed: elapsed,
            targetWpm: targetWpm,
            enforcePace: enforcePace,
            contour: _envelope.summarize(),
          );

          spokenText.value = text;
          matchedWordIndices.value = eval.matchedIndices;
          fluencyScore.value = eval.fluency;
          paceLabel.value = eval.paceLabel;
          diagnosticTip.value = eval.phoneticTip ?? eval.rhythmTip;

          if (eval.isPass) {
            passed = true;
            isListening.value = false;
            soundLevel.value = 0.0;
            speech.stop();
            successHaptic();
            if (eval.isChoppy && targetWpm != null) {
              statusMessage.value =
                  'Cleared! Next time link smoothly near $targetWpm wpm.';
            } else if (eval.rhythmTip != null) {
              statusMessage.value = eval.rhythmTip;
            }
            onPassed();
          } else if (eval.missedAnchors) {
            statusMessage.value = 'Speak the bold key words clearly.';
          } else if (enforcePace && eval.isChoppy && targetWpm != null) {
            final minWpm = (targetWpm * 0.68).round();
            statusMessage.value =
                'Words right, rhythm choppy (${eval.wpm} wpm) — link smoothly at $minWpm+ wpm.';
          }
        },
        onDone: () {
          if (_isDisposed || token != _listenToken) return;
          isListening.value = false;
          soundLevel.value = 0.0;
          if (!passed) {
            statusMessage.value = spokenText.value.trim().isEmpty
                ? 'No speech heard yet. Tap the mic and speak clearly, or record instead.'
                : 'Good try! Say the remaining words smoothly.';
            onStoppedWithoutPass?.call();
          }
        },
      );
    } catch (_) {
      if (!_isDisposed && token == _listenToken) {
        isListening.value = false;
        statusMessage.value =
            'Microphone unavailable — use Record & Compare below.';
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
      if (speech != null && speech.isListening) await speech.cancel();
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
    diagnosticTip.dispose();
  }
}
