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
import 'package:vowl/features/elite_mastery/story_builder/presentation/pages/story_builder_learn_screen.dart';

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

  String sampleLearnJson() => jsonEncode({
    'gameType': 'storyBuilder',
    'phase': 'learn',
    'batchIndex': 1,
    'levels': '1-10',
    'cefr': 'A2',
    'quests': [
      {
        'id': 'ELT_STORYBUILDER_L1_LEARN_Q1',
        'level': 1,
        'phase': 'learn',
        'cefr': 'A2',
        'storyTitle': 'Making Morning Tea',
        'realWorldUse': 'Explaining a daily routine',
        'lines': [
          'Priya filled the cold kettle.',
          'Minutes later, the water boiled.',
          'She poured it into her mug.',
          'Soon the tea was ready to sip.',
        ],
        'links': [
          {
            'fromPhrase': 'cold kettle',
            'toPhrase': 'the water',
            'ruleTag': 'Setup',
            'whyItWorks': 'The kettle must hold water before it boils.',
            'ifSwappedWarning': 'Kettle cannot boil empty!',
          },
          {
            'fromPhrase': 'boiled',
            'toPhrase': 'poured it',
            'ruleTag': 'Pronoun Link',
            'whyItWorks': 'It refers to the boiling water.',
            'ifSwappedWarning': 'Wait until it boils first!',
          },
          {
            'fromPhrase': 'her mug',
            'toPhrase': 'the tea',
            'ruleTag': 'Result',
            'whyItWorks': 'Tea steeps in the mug.',
            'ifSwappedWarning': 'Cannot sip before pouring.',
          },
        ],
        'takeaway': 'Follow nouns and pronouns in order.',
      },
      {
        'id': 'ELT_STORYBUILDER_L1_LEARN_Q2',
        'level': 1,
        'phase': 'learn',
        'cefr': 'A2',
        'storyTitle': 'Catching the Bus',
        'realWorldUse': 'Daily commute',
        'lines': [
          'Tomas walked to the bus stop.',
          'A blue bus opened its doors.',
          'He tapped his card to board.',
          'The bus dropped him downtown.',
        ],
        'links': [
          {
            'fromPhrase': 'bus stop',
            'toPhrase': 'blue bus',
            'ruleTag': 'Arrival',
            'whyItWorks': 'Arrive before boarding.',
            'ifSwappedWarning': 'Must wait at stop first!',
          },
          {
            'fromPhrase': 'doors',
            'toPhrase': 'tapped his card',
            'ruleTag': 'Board',
            'whyItWorks': 'Pay after doors open.',
            'ifSwappedWarning': 'Doors open before paying!',
          },
          {
            'fromPhrase': 'board',
            'toPhrase': 'downtown',
            'ruleTag': 'Arrive',
            'whyItWorks': 'Ride ends downtown.',
            'ifSwappedWarning': 'Cannot exit before boarding!',
          },
        ],
        'takeaway': 'Follow physical movement.',
      },
    ],
  });

  Widget wrap(Widget child) => ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => MaterialApp(home: child),
  );

  testWidgets(
    'shows ShimmerLoading then Break & Link Lab, tests Link & Swap, plays TTS, and completes',
    (tester) async {
      var completed = false;
      await tester.pumpWidget(
        wrap(
          StoryBuilderLearnScreen(
            level: 1,
            assetLoader: (_) async {
              await Future<void>.delayed(const Duration(milliseconds: 20));
              return sampleLearnJson();
            },
            onOverrideComplete: () => completed = true,
          ),
        ),
      );

      expect(find.byType(ShimmerLoading), findsWidgets);

      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpAndSettle();

      expect(find.text('Making Morning Tea'), findsOneWidget);
      expect(find.byKey(const Key('learn_link_why_card')), findsOneWidget);
      expect(find.byKey(const Key('learn_cohesion_chain')), findsOneWidget);
      expect(find.text('Tap a link or swap to continue'), findsOneWidget);

      // Tap Link 1 (Pronoun Link) -> unlocks Next Story CTA
      await tester.ensureVisible(find.byKey(const Key('learn_link_button_1')));
      await tester.tap(find.byKey(const Key('learn_link_button_1')));
      await tester.pumpAndSettle();
      expect(find.text('Next Story'), findsOneWidget);
      expect(
        find.textContaining('It refers to the boiling water.'),
        findsOneWidget,
      );

      // Tap Test Swap 0 -> shows warning banner, plays swapped audio, then restores
      await tester.ensureVisible(find.byKey(const Key('learn_swap_button_0')));
      await tester.tap(find.byKey(const Key('learn_swap_button_0')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('learn_swap_warning_banner')),
        findsOneWidget,
      );
      expect(find.text('Kettle cannot boil empty!'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('learn_audio_button')));
      await tester.tap(find.byKey(const Key('learn_audio_button')));
      verify(
        () => sound.playTts(
          any(that: startsWith('Minutes later, the water boiled.')),
          speed: any(named: 'speed'),
        ),
      ).called(1);

      await tester.ensureVisible(
        find.byKey(const Key('learn_restore_order_button')),
      );
      await tester.tap(find.byKey(const Key('learn_restore_order_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('learn_swap_warning_banner')), findsNothing);

      // Tap TTS audio button again in natural order
      await tester.ensureVisible(find.byKey(const Key('learn_audio_button')));
      await tester.tap(find.byKey(const Key('learn_audio_button')));
      verify(
        () => sound.playTts(
          any(that: startsWith('Priya filled the cold kettle.')),
          speed: any(named: 'speed'),
        ),
      ).called(1);

      await tester.ensureVisible(find.byKey(const Key('learn_line_audio_0')));
      await tester.tap(find.byKey(const Key('learn_line_audio_0')));
      verify(
        () => sound.playTts('Priya filled the cold kettle.', speed: 0.44),
      ).called(1);

      // Advance through both stories via LearnPhaseScaffold CTA
      await tester.tap(find.text('Next Story'));
      await tester.pumpAndSettle();
      expect(find.text('Catching the Bus'), findsOneWidget);
      expect(find.text('Tap a link or swap to continue'), findsOneWidget);

      // Tap link on Story 2 to unlock completion
      await tester.ensureVisible(find.byKey(const Key('learn_link_button_0')));
      await tester.tap(find.byKey(const Key('learn_link_button_0')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue to Practice'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    },
  );

  testWidgets('shows GameErrorView on load failure and retries cleanly', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      wrap(
        StoryBuilderLearnScreen(
          level: 1,
          assetLoader: (_) async {
            attempts++;
            if (attempts == 1) throw Exception('Asset missing');
            return sampleLearnJson();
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
