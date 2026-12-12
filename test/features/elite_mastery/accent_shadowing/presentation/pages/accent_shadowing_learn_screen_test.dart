import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/pages/accent_shadowing_learn_screen.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_card.dart';

class MockSoundService extends Mock implements SoundService {}

class MockHapticService extends Mock implements HapticService {}

class MockSpeechService extends Mock implements SpeechService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockSoundService sound;
  late MockHapticService haptic;
  late MockSpeechService speech;

  setUp(() {
    sound = MockSoundService();
    haptic = MockHapticService();
    speech = MockSpeechService();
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
    when(() => speech.isListening).thenReturn(false);
    when(() => speech.cancel()).thenAnswer((_) async {});
  });

  String sampleLearnJson() => jsonEncode({
    'gameType': 'accentShadowing',
    'phase': 'learn',
    'cefr': 'A2',
    'batchIndex': 1,
    'levels': '1-10',
    'quests': [
      {
        'id': 'ELT_ACCENTSHADOWING_L1_LEARN_Q1',
        'level': 1,
        'cefr': 'A2',
        'difficulty': 1,
        'phase': 'learn',
        'targetPhrase': 'See you tomorrow.',
        'flatBreakdown': 'See / you / to-mor-row',
        'nativeSpokenGuide': 'See-yuh tuh-MOR-oh',
        'ipa': '/siː jə təˈmɒrəʊ/',
        'scenario': 'Wrapping up at work',
        'mouthTip': "Relax 'you' into 'yuh'.",
        'linkingNotes': ["See + you → 'see-yuh'"],
        'speedLevel': 0.85,
        'explanation': "The final content word carries the main beat.",
      },
      {
        'id': 'ELT_ACCENTSHADOWING_L1_LEARN_Q2',
        'level': 1,
        'cefr': 'A2',
        'difficulty': 1,
        'phase': 'learn',
        'targetPhrase': 'Nice to meet you.',
        'flatBreakdown': 'Nice / to / meet / you',
        'nativeSpokenGuide': 'Nice tuh MEET-yuh',
        'ipa': '/naɪs tə ˈmiːt juː/',
        'scenario': 'Greeting someone new',
        'mouthTip': "Soften 'to' to 'tuh'.",
        'linkingNotes': ["to → /tə/"],
        'speedLevel': 0.85,
        'explanation': "Peaks on 'meet' and falls warmly.",
      },
    ],
  });

  Widget wrap(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(home: child),
    );
  }

  group('AccentShadowingLearnScreen (Flat vs. Native Decoder)', () {
    testWidgets(
      'shows ShimmerLoading then ContrastCard, flips contrast, plays calibrated audio, and completes',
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
            AccentShadowingLearnScreen(
              level: 1,
              voiceController: controller,
              assetLoader: (_) async {
                await Future<void>.delayed(const Duration(milliseconds: 20));
                return sampleLearnJson();
              },
              onCompleteOverride: () => completed = true,
            ),
          ),
        );

        // Loading shimmer visible initially
        expect(find.byType(GameShimmerLoading), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.byType(AccentShadowingContrastCard), findsOneWidget);
        expect(find.text('Phrase 1 of 2'), findsOneWidget);
        expect(find.text('See-yuh tuh-MOR-oh'), findsOneWidget);
        // Phrase card + explanation card both provide inline translation
        expect(find.text('Translate'), findsAtLeastNWidgets(2));

        // Flip from Native Flow to Flat Words
        final toggle = find.byKey(const Key('learn_contrast_toggle'));
        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(find.text('See / you / to-mor-row'), findsOneWidget);

        // Tap Hear Native -> calibrated speed (0.50 * 0.85 = 0.425)
        final audioBtn = find.byKey(const Key('learn_audio_button'));
        await tester.ensureVisible(audioBtn);
        await tester.tap(audioBtn);
        await tester.pumpAndSettle();
        verify(
          () => sound.playTts(
            'See you tomorrow.',
            speed: any(named: 'speed', that: closeTo(0.425, 0.002)),
          ),
        ).called(1);

        // Advance from Phrase 1 -> Phrase 2 -> Complete
        final nextPhrase = find.text('Next Phrase');
        await tester.ensureVisible(nextPhrase);
        await tester.tap(nextPhrase);
        await tester.pumpAndSettle();
        expect(find.text('Phrase 2 of 2'), findsOneWidget);
        expect(find.text('Start Practice'), findsOneWidget);

        final startPractice = find.text('Start Practice');
        await tester.ensureVisible(startPractice);
        await tester.tap(startPractice);
        await tester.pumpAndSettle();
        expect(completed, isTrue);

        controller.dispose();
      },
    );

    testWidgets(
      'shows GameErrorView when asset loading fails and recovers on Retry',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        int calls = 0;
        await tester.pumpWidget(
          wrap(
            AccentShadowingLearnScreen(
              level: 1,
              assetLoader: (_) async {
                calls++;
                if (calls == 1) throw Exception('missing asset');
                return sampleLearnJson();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GameErrorView), findsOneWidget);

        final retryBtn = find.text('TRY AGAIN');
        await tester.ensureVisible(retryBtn);
        await tester.tap(retryBtn);
        await tester.pumpAndSettle();

        expect(find.byType(AccentShadowingContrastCard), findsOneWidget);
      },
    );
  });
}
