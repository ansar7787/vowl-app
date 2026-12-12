import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/utils/audio_recording_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_diagnostics.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';

/// Manages local microphone recording and A/B native-vs-user comparison playback.
class AccentShadowingCompareRecorder {
  final AudioRecordingService? Function() _recorderGetter;
  final SoundService? Function() _soundGetter;
  final VoidCallback _onSelectionHaptic;

  final ValueNotifier<bool> isRecording = ValueNotifier(false);
  final ValueNotifier<bool> hasRecording = ValueNotifier(false);
  final ValueNotifier<bool> hasPlayedComparison = ValueNotifier(false);
  final ValueNotifier<bool> isPlayingBack = ValueNotifier(false);
  final ValueNotifier<String> playingLabel = ValueNotifier('');
  final ValueNotifier<double> soundLevel = ValueNotifier(0.0);
  final ValueNotifier<String?> statusMessage = ValueNotifier(null);
  final ValueNotifier<AcousticContourSummary> recordedContour = ValueNotifier(
    AcousticContourSummary.empty,
  );

  final SpeechEnvelopeTracker _envelope = SpeechEnvelopeTracker();

  StreamSubscription<Amplitude>? _amplitudeSub;
  DateTime? _recordStartTime;
  Duration _recordDuration = const Duration(milliseconds: 1200);
  double _maxSoundLevel = 0.0;
  String? _recordingPath;
  int _playbackToken = 0;
  bool _busy = false;
  bool _disposed = false;

  AccentShadowingCompareRecorder({
    required AudioRecordingService? Function() recorderGetter,
    required SoundService? Function() soundGetter,
    required VoidCallback onSelectionHaptic,
  }) : _recorderGetter = recorderGetter,
       _soundGetter = soundGetter,
       _onSelectionHaptic = onSelectionHaptic;

  void reset() {
    if (_disposed) return;
    _playbackToken++;
    isPlayingBack.value = false;
    playingLabel.value = '';
    isRecording.value = false;
    hasRecording.value = false;
    hasPlayedComparison.value = false;
    soundLevel.value = 0.0;
    statusMessage.value = null;
    recordedContour.value = AcousticContourSummary.empty;
    _envelope.reset();
    _recordingPath = null;
  }

  Future<void> playTts({
    required String text,
    required double speedMultiplier,
    required String label,
    required Future<void> Function() stopListening,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _disposed) return;
    await stopListening();
    await stopRecordingIfActive();

    final token = ++_playbackToken;
    isPlayingBack.value = true;
    playingLabel.value = label;
    _onSelectionHaptic();

    try {
      stopSpeakerButtons();
      final sound = _soundGetter();
      await sound?.stopTts();
      await sound?.playTts(
        trimmed,
        speed: AccentShadowingEvaluator.toCalibratedTtsRate(speedMultiplier),
      );
    } catch (_) {
    } finally {
      if (!_disposed && token == _playbackToken) {
        isPlayingBack.value = false;
        playingLabel.value = '';
      }
    }
  }

  Future<void> startRecording({
    required Future<void> Function() stopListening,
  }) async {
    if (_disposed || _busy || isRecording.value) return;
    _busy = true;
    final recorder = _recorderGetter();
    if (recorder == null) {
      _busy = false;
      statusMessage.value = 'Audio recorder unavailable in this environment.';
      return;
    }

    try {
      stopSpeakerButtons();
      await _soundGetter()?.stopTts();
      await _soundGetter()?.stopAudio();
      await stopListening();

      if (!await recorder.hasPermission()) {
        statusMessage.value =
            'Microphone permission is needed to record your voice.';
        return;
      }

      if (await recorder.startRecording() && !_disposed) {
        _onSelectionHaptic();
        isRecording.value = true;
        hasRecording.value = false;
        hasPlayedComparison.value = false;
        recordedContour.value = AcousticContourSummary.empty;
        _envelope.start();
        _recordingPath = null;
        _maxSoundLevel = 0.0;
        _recordStartTime = DateTime.now();
        statusMessage.value = null;

        await _amplitudeSub?.cancel();
        _amplitudeSub = recorder
            .onAmplitudeChanged(const Duration(milliseconds: 60))
            .listen((amp) {
              if (_disposed) return;
              final norm = ((amp.current + 50.0) / 50.0).clamp(0.0, 1.0);
              soundLevel.value = norm;
              _envelope.record(norm);
              if (norm > _maxSoundLevel) _maxSoundLevel = norm;
            });
      }
    } catch (_) {
      if (!_disposed) {
        statusMessage.value = 'Could not start recording. Please try again.';
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> stopRecording() async {
    if (_disposed || _busy || !isRecording.value) return;
    _busy = true;
    try {
      _onSelectionHaptic();
      final path = await _recorderGetter()?.stopRecording();
      await _amplitudeSub?.cancel();
      _amplitudeSub = null;
      if (_recordStartTime != null) {
        _recordDuration = DateTime.now().difference(_recordStartTime!);
      }
      if (_disposed) return;
      isRecording.value = false;
      soundLevel.value = 0.0;

      if (path == null ||
          _recordDuration.inMilliseconds < 400 ||
          _maxSoundLevel < 0.03) {
        _recordingPath = null;
        hasRecording.value = false;
        recordedContour.value = AcousticContourSummary.empty;
        statusMessage.value =
            'We could not hear you clearly. Try speaking closer.';
      } else {
        _recordingPath = path;
        hasRecording.value = true;
        recordedContour.value = _envelope.summarize();
        statusMessage.value = null;
      }
    } catch (_) {
      if (!_disposed) isRecording.value = false;
    } finally {
      _busy = false;
    }
  }

  Future<void> stopRecordingIfActive() async {
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    try {
      final recorder = _recorderGetter();
      if (recorder != null && recorder.isRecording) {
        await recorder.stopRecording();
      }
    } catch (_) {}
    if (!_disposed) {
      isRecording.value = false;
      soundLevel.value = 0.0;
    }
  }

  Future<void> playComparison({
    required String targetText,
    double speedMultiplier = 1.0,
  }) async {
    final path = _recordingPath;
    if (_disposed || path == null || isPlayingBack.value) return;

    final token = ++_playbackToken;
    isPlayingBack.value = true;
    playingLabel.value = 'native';
    _onSelectionHaptic();

    try {
      stopSpeakerButtons();
      final sound = _soundGetter();
      await sound?.playTts(
        targetText,
        speed: AccentShadowingEvaluator.toCalibratedTtsRate(speedMultiplier),
      );
      if (_disposed || token != _playbackToken) return;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (_disposed || token != _playbackToken) return;

      playingLabel.value = 'user';
      await sound?.playFile(path);
      await Future<void>.delayed(
        _recordDuration + const Duration(milliseconds: 250),
      );
      if (!_disposed && token == _playbackToken) {
        hasPlayedComparison.value = true;
      }
    } catch (_) {
    } finally {
      if (!_disposed && token == _playbackToken) {
        isPlayingBack.value = false;
        playingLabel.value = '';
      }
    }
  }

  void stopSpeakerButtons() => PhaseTtsHelper.stopAll();

  void stopPlaybackToken() {
    _playbackToken++;
    if (!_disposed) {
      isPlayingBack.value = false;
      playingLabel.value = '';
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _playbackToken++;
    _amplitudeSub?.cancel();
    _amplitudeSub = null;
    try {
      final recorder = _recorderGetter();
      if (recorder != null && recorder.isRecording) {
        recorder.stopRecording();
      }
    } catch (_) {}
    isRecording.dispose();
    hasRecording.dispose();
    hasPlayedComparison.dispose();
    isPlayingBack.dispose();
    playingLabel.dispose();
    soundLevel.dispose();
    statusMessage.dispose();
    recordedContour.dispose();
  }
}
