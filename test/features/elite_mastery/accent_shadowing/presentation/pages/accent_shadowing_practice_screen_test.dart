import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:speech_to_text/speech_to_text.dart' show ListenMode;
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/pages/accent_shadowing_practice_screen.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_pacing_strip.dart';

class MockSoundService extends Mock implements SoundService {}

class MockHapticService extends Mock implements HapticService {}

class FakeSpeechService implements SpeechService {
  SpeechResultCallback? onResult;
  bool _listening = false;

  @override
  bool get isListening => _listening;

  @override
  bool get isPlaying => false;

  @override
  Future<void> cancel() async => _listening = false;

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
    this.onResult = onResult;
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
  Future<void> stop() async => _listening = false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockSoundService sound;
  late MockHapticService haptic;
  late FakeSpeechService speech;

  setUp(() {
    sound = MockSoundService();
    haptic = MockHapticService();
    speech = FakeSpeechService();
    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(() => haptic.isHapticsEnabled).thenReturn(true);
    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => haptic.light()).thenAnswer((_) async {});
    when(() => haptic.success()).thenAnswer((_) async {});
    when(() => haptic.error()).thenAnswer((_) async {});
    when(() => haptic.warning()).thenAnswer((_) async {});
    when(() => haptic.heavy()).thenAnswer((_) async {});
    when(() => haptic.rhythmicTick()).thenAnswer((_) async {});
    when(
      () => sound.playTts(
        any(),
        speed: any(named: 'speed'),
        locale: any(named: 'locale'),
        pauseMarkers: any(named: 'pauseMarkers'),
      ),
    ).thenAnswer((_) async {});
  });

  String samplePracticeJson() => jsonEncode({
    'gameType': 'accentShadowing',
    'phase': 'practice',
    'cefr': 'A2',
    'batchIndex': 1,
    'levels': '1-10',
    'quests': [
      {
        'id': 'ELT_ACCENTSHADOWING_L1_PRACTICE_Q1',
        'level': 1,
        'cefr': 'A2',
        'difficulty': 1,
        'phase': 'practice',
        'instruction':
            'Shadow along with the sweep bar, then repeat from memory.',
        'targetPhrase': 'See you tomorrow.',
        'ipa': '/siː jə təˈmɒrəʊ/',
        'scenario': 'Saying goodbye',
        'speedLevel': 0.85,
        'words': ['See', 'you', 'tomorrow.'],
        'anchorIndices': [0, 2],
        'spokenCues': 'See-yuh tuh-MOR-oh',
        'paceDurationMs': 1900,
        'acceptedVariants': ['see ya tomorrow'],
        'hint': "Keep 'you' quick and light.",
        'explanation': "'See' and 'tomorrow' anchor the beat.",
      },
    ],
  });

  Widget wrap(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(home: child),
    );
  }

  group('AccentShadowingPracticeScreen (Fading-Cue Coaching Lab)', () {
    testWidgets(
      'gates CTA until Pass 1 and Pass 2 complete, fades weak words in Pass 2, and toggles Peek/Speed',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        bool completed = false;
        final controller = AccentShadowingVoiceController(
          soundService: sound,
          hapticService: haptic,
          speechService: speech,
        );

        await tester.pumpWidget(
          wrap(
            AccentShadowingPracticeScreen(
              level: 1,
              voiceController: controller,
              assetLoader: (_) async => samplePracticeJson(),
              onCompleteOverride: () => completed = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AccentShadowingPacingStrip), findsOneWidget);
        expect(find.text('PASS 1 OF 2 • TEMPO SWEEP'), findsOneWidget);

        // Cannot skip before Pass 1 clears
        final ctaPass1 = find.text('Shadow Pass 1 to Continue');
        await tester.ensureVisible(ctaPass1);
        await tester.tap(ctaPass1);
        await tester.pumpAndSettle();
        expect(completed, isFalse);

        // Toggle 0.75x Slow speed and hear sweep
        final speedToggle = find.byKey(const Key('practice_speed_toggle'));
        await tester.ensureVisible(speedToggle);
        await tester.tap(speedToggle);
        await tester.pumpAndSettle();
        expect(find.text('0.75x Slow'), findsOneWidget);

        final audioBtn = find.byKey(const Key('practice_audio_button'));
        await tester.ensureVisible(audioBtn);
        await tester.tap(audioBtn);
        await tester.pump(const Duration(milliseconds: 100));
        verify(
          () => sound.playTts(
            'See you tomorrow.',
            speed: any(named: 'speed', that: closeTo(0.33, 0.002)),
          ),
        ).called(1);

        // Shadow Pass 1 via live speech
        final micBtn = find.byKey(const Key('practice_mic_button'));
        await tester.ensureVisible(micBtn);
        await tester.tap(micBtn);
        await tester.pump();
        speech.onResult?.call(['See you tomorrow'], true);
        await tester.pumpAndSettle();

        // Advance to Pass 2
        expect(find.text('NEXT: MEMORY ECHO (PASS 2)'), findsOneWidget);
        final nextBtn = find.text('NEXT: MEMORY ECHO (PASS 2)');
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(find.text('PASS 2 OF 2 • MEMORY ECHO'), findsOneWidget);
        // 'you' (index 1) is faded into bullet mask in Pass 2
        expect(find.text('•••'), findsOneWidget);

        // Toggle Peek reveals 'you'
        final peekBtn = find.byKey(const Key('practice_peek_button'));
        await tester.ensureVisible(peekBtn);
        await tester.tap(peekBtn);
        await tester.pumpAndSettle();
        expect(find.text('you'), findsOneWidget);

        // Shadow Pass 2 -> completes Practice phase
        await tester.ensureVisible(micBtn);
        await tester.tap(micBtn);
        await tester.pump();
        speech.onResult?.call(['see ya tomorrow'], true);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('practice_explanation_card')),
          findsOneWidget,
        );
        final startMastery = find.text('START MASTERY');
        await tester.ensureVisible(startMastery);
        await tester.tap(startMastery);
        await tester.pumpAndSettle();
        expect(completed, isTrue);

        controller.dispose();
      },
    );

    testWidgets('shows GameErrorView when practice asset load fails', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          AccentShadowingPracticeScreen(
            level: 1,
            assetLoader: (_) async => throw Exception('missing'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GameErrorView), findsOneWidget);
    });
  });
}
