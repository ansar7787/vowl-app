import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:speech_to_text/speech_to_text.dart' show ListenMode;
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/audio_recording_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/data/models/elite_mastery_quest_model.dart';

class MockSoundService extends Mock implements SoundService {}

class MockHapticService extends Mock implements HapticService {}

class MockAudioRecordingService extends Mock implements AudioRecordingService {}

class FakeSpeechService implements SpeechService {
  bool _listening = false;
  SpeechResultCallback? capturedOnResult;
  VoidCallback? capturedOnDone;
  int cancelCalls = 0;
  int stopCalls = 0;

  @override
  bool get isListening => _listening;

  @override
  bool get isPlaying => false;

  @override
  Future<void> cancel() async {
    cancelCalls++;
    _listening = false;
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> initializeStt() async => true;

  @override
  Future<void> listen({
    required SpeechResultCallback onResult,
    required VoidCallback onDone,
    Function(double)? onSoundLevelChange,
    String? localeId,
    Duration? pauseFor,
    ListenMode listenMode = ListenMode.dictation,
  }) async {
    _listening = true;
    capturedOnResult = onResult;
    capturedOnDone = onDone;
  }

  @override
  Future<void> setSpeechRate(double rate) async {}

  @override
  void setWordCallback(Function(String)? callback) {}

  @override
  Future<void> speak(
    String text, {
    double rate = 0.5,
    String locale = 'en-US',
  }) async {}

  @override
  Future<void> stop() async {
    stopCalls++;
    _listening = false;
  }
}

void main() {
  late MockSoundService sound;
  late MockHapticService haptic;
  late MockAudioRecordingService recorder;
  late FakeSpeechService speech;
  late AccentShadowingVoiceController controller;

  setUp(() {
    sound = MockSoundService();
    haptic = MockHapticService();
    recorder = MockAudioRecordingService();
    speech = FakeSpeechService();

    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(
      () => sound.playTts(
        any(),
        speed: any(named: 'speed'),
        locale: any(named: 'locale'),
        pauseMarkers: any(named: 'pauseMarkers'),
      ),
    ).thenAnswer((_) async {});
    when(() => recorder.isRecording).thenReturn(false);

    controller = AccentShadowingVoiceController(
      speechService: speech,
      audioRecorder: recorder,
      soundService: sound,
      hapticService: haptic,
    );
  });

  tearDown(() {
    controller.dispose();
  });

  group('AccentShadowingVoiceController unit tests', () {
    test('calibrates human speed multipliers against 0.50 base rate', () {
      expect(
        AccentShadowingVoiceController.toCalibratedTtsRate(0.75),
        closeTo(0.375, 0.001),
      );
      expect(
        AccentShadowingVoiceController.toCalibratedTtsRate(1.0),
        closeTo(0.50, 0.001),
      );
      expect(
        AccentShadowingVoiceController.toCalibratedTtsRate(1.05),
        closeTo(0.525, 0.001),
      );
      expect(AccentShadowingVoiceController.toCalibratedTtsRate(3.0), 0.58);
      expect(AccentShadowingVoiceController.toCalibratedTtsRate(0.1), 0.30);
    });

    test('formats flat spaced breakdown cleanly', () {
      expect(
        AccentShadowingVoiceController.toSpacedFlatText('See you tomorrow.'),
        'See, you, tomorrow.',
      );
    });

    test('evaluateTranscript matches exact phrase, variants, and partials', () {
      final words = ['See', 'you', 'tomorrow.'];

      final exact = AccentShadowingVoiceController.evaluateTranscript(
        transcript: 'See you tomorrow',
        targetWords: words,
      );
      expect(exact.isPass, isTrue);
      expect(exact.matchedIndices, {0, 1, 2});
      expect(exact.fluency, greaterThanOrEqualTo(0.92));

      final variant = AccentShadowingVoiceController.evaluateTranscript(
        transcript: 'see ya tomorrow',
        targetWords: words,
        acceptedVariants: const ['see ya tomorrow'],
      );
      expect(variant.isPass, isTrue);
      expect(variant.fluency, 1.0);

      final partial = AccentShadowingVoiceController.evaluateTranscript(
        transcript: 'see',
        targetWords: words,
      );
      expect(partial.isPass, isFalse);
      expect(partial.matchedIndices, {0});
      expect(partial.fluency, closeTo(1 / 3, 0.01));
    });

    test(
      'live shadowing stops TTS before listening and passes on match',
      () async {
        bool passed = false;
        await controller.startLiveShadowing(
          targetWords: const ['See', 'you', 'tomorrow.'],
          onPassed: () => passed = true,
        );

        verify(() => sound.stopTts()).called(greaterThanOrEqualTo(1));
        expect(controller.isListening.value, isTrue);

        speech.capturedOnResult?.call(['See you'], false);
        expect(passed, isFalse);
        expect(controller.matchedWordIndices.value, {0, 1});

        speech.capturedOnResult?.call(['See you tomorrow'], true);
        expect(passed, isTrue);
        expect(controller.isListening.value, isFalse);
        expect(controller.fluencyScore.value, greaterThanOrEqualTo(0.92));
      },
    );

    test('playTts uses calibrated rate and resets playback state', () async {
      await controller.playTts(
        text: 'See you tomorrow.',
        speedMultiplier: 0.85,
        label: 'native',
      );
      verify(
        () => sound.playTts(
          'See you tomorrow.',
          speed: any(named: 'speed', that: closeTo(0.425, 0.002)),
        ),
      ).called(1);
      expect(controller.isPlayingBack.value, isFalse);
      expect(controller.playingLabel.value, '');
    });

    test(
      'evaluateTranscript matches colloquial connected speech reductions and contractions',
      () {
        final evalGonna = AccentShadowingEvaluator.evaluateTranscript(
          transcript: "I'm gonna check it",
          targetWords: const ['I', 'am', 'going', 'to', 'check', 'it.'],
        );
        expect(evalGonna.isPass, isTrue);
        expect(
          evalGonna.matchedIndices.containsAll({0, 1, 2, 3, 4, 5}),
          isTrue,
        );

        final evalYa = AccentShadowingEvaluator.evaluateTranscript(
          transcript: 'See ya tomorrow',
          targetWords: const ['See', 'you', 'tomorrow.'],
        );
        expect(evalYa.isPass, isTrue);
      },
    );

    test('resolveMasteryDurationSeconds scales for longer C1/C2 phrases', () {
      expect(AccentShadowingEvaluator.resolveMasteryDurationSeconds(1, 3), 30);
      expect(AccentShadowingEvaluator.resolveMasteryDurationSeconds(10, 3), 22);
      expect(
        AccentShadowingEvaluator.resolveMasteryDurationSeconds(10, 14),
        40,
      );
    });

    test(
      'enforcePace blocks choppy slow reading in Mastery while Coaching stays permissive',
      () {
        final slowMastery = AccentShadowingEvaluator.evaluateTranscript(
          transcript: 'Could I have some water',
          targetWords: const ['Could', 'I', 'have', 'some', 'water?'],
          elapsed: const Duration(milliseconds: 6200),
          targetWpm: 100,
          enforcePace: true,
        );
        expect(slowMastery.isChoppy, isTrue);
        expect(slowMastery.isPass, isFalse);
        expect(slowMastery.paceLabel, contains('A bit slow'));

        final slowPractice = AccentShadowingEvaluator.evaluateTranscript(
          transcript: 'Could I have some water',
          targetWords: const ['Could', 'I', 'have', 'some', 'water?'],
          elapsed: const Duration(milliseconds: 6200),
          targetWpm: 100,
          enforcePace: false,
        );
        expect(slowPractice.isChoppy, isTrue);
        expect(slowPractice.isPass, isTrue);
      },
    );

    test('extractMissedChunk isolates missing weak-link span', () {
      expect(
        AccentShadowingEvaluator.extractMissedChunk(
          const ['Would', 'you', 'mind', 'turning', 'down'],
          const {0, 1, 4},
        ),
        'mind turning down',
      );
      expect(
        AccentShadowingEvaluator.extractMissedChunk(
          const ['See', 'you', 'tomorrow.'],
          const {0, 1, 2},
        ),
        isEmpty,
      );
    });

    test(
      'playThenShadow plays native audio then opens live mic automatically',
      () async {
        bool passed = false;
        await controller.playThenShadow(
          text: 'See you tomorrow.',
          speedMultiplier: 0.90,
          targetWords: const ['See', 'you', 'tomorrow.'],
          onPassed: () => passed = true,
        );

        verify(
          () => sound.playTts(
            'See you tomorrow.',
            speed: any(named: 'speed', that: closeTo(0.45, 0.002)),
          ),
        ).called(1);
        expect(controller.isListening.value, isTrue);

        speech.capturedOnResult?.call(['See you tomorrow'], true);
        expect(passed, isTrue);
      },
    );
  });

  group('Curriculum JSON schema & CEFR band validation (60 files)', () {
    test('all 60 JSONs exist, hold 30 quests/file, and tag CEFR A2-C2', () {
      const root = 'assets/curriculum/elite_mastery';
      final expectedCefr = <int, String>{
        1: 'A2',
        4: 'A2',
        5: 'B1',
        8: 'B1',
        9: 'B2',
        12: 'B2',
        13: 'C1',
        16: 'C1',
        17: 'C2',
        20: 'C2',
      };

      for (int batch = 1; batch <= 20; batch++) {
        final start = (batch - 1) * 10 + 1;
        final end = batch * 10;
        for (final phase in ['learn', 'practice', 'mastery']) {
          final file = File(
            '$root/accentShadowing_${phase}_${start}_$end.json',
          );
          expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
          final decoded =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          final quests = decoded['quests'] as List<dynamic>;
          expect(
            quests.length,
            30,
            reason: '${file.path} should have 30 quests',
          );
          if (expectedCefr.containsKey(batch)) {
            expect(decoded['cefr'], expectedCefr[batch]);
          }
          final firstQuest = Map<String, dynamic>.from(quests.first as Map);
          expect(firstQuest.containsKey('targetWpm'), isTrue);
          if (phase == 'learn') {
            expect(firstQuest['stressIndices'], isA<List<dynamic>>());
            expect(firstQuest['intonationTone'], isNotNull);
          }
          if (phase == 'practice') {
            expect(firstQuest['intonationTone'], isNotNull);
          }
          if (phase == 'mastery') {
            expect(firstQuest['acceptedVariants'], isA<List<dynamic>>());
            expect(firstQuest['options'], isA<List<dynamic>>());
            final parsed = EliteMasteryQuestModel.fromJson(firstQuest);
            expect(parsed.subtype, GameSubtype.accentShadowing);
            expect(parsed.interactionType, InteractionType.speaking);
            expect(parsed.options, isNotNull);
          }
        }
      }
    });
  });
}
