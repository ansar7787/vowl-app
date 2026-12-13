import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/elite_mastery/story_builder/presentation/pages/story_builder_practice_screen.dart';

class _MockSoundService extends Mock implements SoundService {}

class _MockHapticService extends Mock implements HapticService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSoundService sound;
  late _MockHapticService haptic;
  late _MockTtsService tts;
  late _MockLocaleService locale;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    await di.sl.reset();
    sound = _MockSoundService();
    haptic = _MockHapticService();
    tts = _MockTtsService();
    locale = _MockLocaleService();

    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(() => sound.playClick()).thenAnswer((_) async {});
    when(() => sound.playCorrect()).thenAnswer((_) async {});
    when(() => sound.playWrong()).thenAnswer((_) async {});
    when(
      () => sound.playTts(
        any(),
        speed: any(named: 'speed'),
        locale: any(named: 'locale'),
        pauseMarkers: any(named: 'pauseMarkers'),
      ),
    ).thenAnswer((_) async {});
    when(() => haptic.light()).thenAnswer((_) async {});
    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => haptic.success()).thenAnswer((_) async {});
    when(() => haptic.error()).thenAnswer((_) async {});
    when(() => tts.isSpeakingNotifier).thenReturn(ValueNotifier(false));
    when(
      () => tts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => tts.stop()).thenAnswer((_) async {});
    when(() => locale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => locale.tr(any(), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.positionalArguments.first as String);

    di.sl.registerSingleton<SoundService>(sound);
    di.sl.registerSingleton<HapticService>(haptic);
    di.sl.registerSingleton<TtsService>(tts);
    di.sl.registerSingleton<LocaleService>(locale);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  String samplePracticeJson() => jsonEncode({
    'gameType': 'storyBuilder',
    'phase': 'practice',
    'batchIndex': 1,
    'levels': '1-10',
    'cefr': 'A2',
    'quests': [
      {
        'id': 'ELT_STORYBUILDER_L1_PRACTICE_Q1',
        'level': 1,
        'phase': 'practice',
        'cefr': 'A2',
        'storyTitle': 'Making Morning Tea',
        'realWorldUse': 'Routine order',
        'brokenStory': [
          'Priya filled the cold kettle.',
          'Minutes later, the water boiled.',
          'Soon the tea was ready to sip.',
          'She poured it into her mug.',
        ],
        'glitchedIndex': 2,
        'targetGapIndex': 3,
        'lineFeedback': [
          'Line 1 starts the routine.',
          'Boiling comes next.',
          'Good catch! Sipping belongs at the end.',
          'Pouring happens before sipping.',
        ],
        'healExplanation': 'Sip the tea only after pouring it.',
        'hint': 'Look for the line that happens last.',
      },
    ],
  });

  Widget wrap(Widget child) => ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => MaterialApp(home: child),
  );

  testWidgets(
    'gates CTA until healed, coaches wrong line/gap, heals story, and completes',
    (tester) async {
      var completed = false;
      await tester.pumpWidget(
        wrap(
          StoryBuilderPracticeScreen(
            level: 1,
            assetLoader: (_) async {
              await Future<void>.delayed(const Duration(milliseconds: 20));
              return samplePracticeJson();
            },
            onOverrideComplete: () => completed = true,
          ),
        ),
      );

      expect(find.byType(ShimmerLoading), findsWidgets);

      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpAndSettle();

      // Scaffold bottom CTA must NOT skip phase before healing
      expect(find.text('Fix the story first'), findsOneWidget);
      await tester.tap(find.text('Fix the story first'));
      await tester.pumpAndSettle();
      expect(completed, isFalse);

      // Tap healthy line 0 -> coaching + emerald checkmark; repeat tap avoids repeat wrong SFX
      await tester.ensureVisible(find.byKey(const Key('practice_line_0')));
      await tester.tap(find.byKey(const Key('practice_line_0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('practice_coaching_card')), findsOneWidget);
      expect(find.text('Line 1 starts the routine.'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);

      await tester.tap(find.byKey(const Key('practice_line_0')));
      await tester.pumpAndSettle();
      verify(() => sound.playWrong()).called(1);

      // Tap glitched line 2 -> reveals picked banner + gaps
      await tester.ensureVisible(find.byKey(const Key('practice_line_2')));
      await tester.tap(find.byKey(const Key('practice_line_2')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('practice_picked_line_banner')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const Key('practice_picked_audio_button')),
      );
      await tester.tap(find.byKey(const Key('practice_picked_audio_button')));
      verify(() => sound.playTts(any(), speed: 0.44)).called(1);

      // Tap wrong gap 0 -> coaching tip
      await tester.ensureVisible(find.byKey(const Key('practice_gap_0')));
      await tester.tap(find.byKey(const Key('practice_gap_0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('practice_coaching_card')), findsOneWidget);

      // Tap target gap 3 -> heals story, plays TTS, enables START MASTERY
      await tester.ensureVisible(find.byKey(const Key('practice_gap_3')));
      await tester.tap(find.byKey(const Key('practice_gap_3')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('practice_healed_story_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('practice_streak_badge')), findsOneWidget);
      expect(find.text('Start Challenge'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('practice_audio_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('practice_audio_button')));
      verify(() => sound.playTts(any(), speed: any(named: 'speed'))).called(1);

      await tester.tap(find.text('Start Challenge'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    },
  );

  testWidgets('renders GameErrorView on empty quests and recovers on retry', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      wrap(
        StoryBuilderPracticeScreen(
          level: 1,
          assetLoader: (_) async {
            attempts++;
            if (attempts == 1) {
              return jsonEncode({
                'gameType': 'storyBuilder',
                'phase': 'practice',
                'batchIndex': 1,
                'levels': '1-10',
                'cefr': 'A2',
                'quests': [],
              });
            }
            return samplePracticeJson();
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);

    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.text('Making Morning Tea'), findsOneWidget);
  });
}
