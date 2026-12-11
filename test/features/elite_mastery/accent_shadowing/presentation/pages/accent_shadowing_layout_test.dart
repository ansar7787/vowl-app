import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/pages/accent_shadowing_learn_screen.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/pages/accent_shadowing_practice_screen.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/pages/accent_shadowing_screen.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';

class MockEliteMasteryBloc
    extends MockBloc<EliteMasteryEvent, EliteMasteryState>
    implements EliteMasteryBloc {}

class MockThemeCubit extends MockCubit<ThemeState> implements ThemeCubit {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockSoundService extends Mock implements SoundService {}

class MockHapticService extends Mock implements HapticService {}

class MockTtsService extends Mock implements TtsService {}

class FakeEliteMasteryEvent extends Fake implements EliteMasteryEvent {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sizes = <({String name, Size size})>[
    (name: '320x568 small phone', size: const Size(320, 568)),
    (name: '375x812 standard phone', size: const Size(375, 812)),
    (name: '430x932 large phone', size: const Size(430, 932)),
    (name: '768x1024 tablet', size: const Size(768, 1024)),
  ];

  final learnJson = jsonEncode({
    'gameType': 'accentShadowing',
    'phase': 'learn',
    'cefr': 'A2',
    'batchIndex': 1,
    'levels': '1-10',
    'quests': [
      {
        'id': 'ELT_ACCENTSHADOWING_L10_LEARN_Q3',
        'level': 10,
        'cefr': 'A2',
        'difficulty': 1,
        'phase': 'learn',
        'targetPhrase': 'Would you mind turning the volume down a little?',
        'flatBreakdown':
            'Would / you / mind / turn-ing / the / vol-ume / down / a / lit-tle',
        'nativeSpokenGuide':
            'Wuh-juh MAIND TUR-ning thuh VAWL-yoom DOWN-uh li-tl?',
        'ipa': '/wʊdʒə ˈmaɪnd ˈtɜːnɪŋ ðə ˈvɒljuːm ˈdaʊn‿ə ˈlɪtl/',
        'scenario': 'Making a polite request in a shared workspace',
        'mouthTip': "Blend 'Would you' into 'wuh-juh' and soften 'a little'.",
        'linkingNotes': ['Would + you → /dʒ/', 'down + a → down-uh'],
        'speedLevel': 1.0,
        'explanation':
            'Across word boundaries, /d/ + /j/ naturally merges into /dʒ/.',
      },
    ],
  });

  final practiceJson = jsonEncode({
    'gameType': 'accentShadowing',
    'phase': 'practice',
    'cefr': 'A2',
    'batchIndex': 1,
    'levels': '1-10',
    'quests': [
      {
        'id': 'ELT_ACCENTSHADOWING_L10_PRACTICE_Q3',
        'level': 10,
        'cefr': 'A2',
        'difficulty': 1,
        'phase': 'practice',
        'instruction':
            'Shadow along with the sweep bar, then repeat from memory.',
        'targetPhrase': 'Would you mind turning the volume down a little?',
        'ipa': '/wʊdʒə ˈmaɪnd ˈtɜːnɪŋ ðə ˈvɒljuːm ˈdaʊn‿ə ˈlɪtl/',
        'scenario': 'Making a polite request in a shared workspace',
        'speedLevel': 1.0,
        'words': [
          'Would',
          'you',
          'mind',
          'turning',
          'the',
          'volume',
          'down',
          'a',
          'little?',
        ],
        'anchorIndices': [2, 3, 5, 6],
        'spokenCues': 'Wuh-juh MAIND TUR-ning thuh VAWL-yoom DOWN-uh li-tl?',
        'paceDurationMs': 3100,
        'acceptedVariants': ['would you mind turning the volume down a little'],
        'hint': "Let 'Would' and 'you' merge into 'wuh-juh'.",
        'explanation': 'Across word boundaries, /d/ + /j/ merges into /dʒ/.',
      },
    ],
  });

  final masteryQuest = const EliteMasteryQuest(
    id: 'ELT_ACCENTSHADOWING_L10_MASTERY_Q3',
    instruction: 'Shadow at native speed before the timer runs out.',
    difficulty: 1,
    subtype: GameSubtype.accentShadowing,
    interactionType: InteractionType.speaking,
    word: 'Would you mind turning the volume down a little?',
    text: 'Would you mind turning the volume down a little?',
    textToSpeak: 'Would you mind turning the volume down a little?',
    targetAccent: '/wʊdʒə ˈmaɪnd ˈtɜːnɪŋ ðə ˈvɒljuːm ˈdaʊn‿ə ˈlɪtl/',
    shadowingFocus: "Blend 'Would you' into /wʊdʒə/.",
    usageContext: 'Shared workspace request',
    sentences: [
      'Would',
      'you',
      'mind',
      'turning',
      'the',
      'volume',
      'down',
      'a',
      'little?',
    ],
    correctOrder: [2, 3, 5, 6],
    visualMetaphor: 'rise',
    speedMultiplier: 1.05,
    difficultyTier: 'A2 • Brisk Native',
    hint: "Let 'Would' and 'you' merge.",
    explanation: 'Across word boundaries, /d/ + /j/ merges into /dʒ/.',
  );

  setUpAll(() {
    registerFallbackValue(FakeEliteMasteryEvent());
  });

  group('AccentShadowing Responsive Layout & 1.5x TextScale Tests', () {
    for (final entry in sizes) {
      testWidgets(
        'Learn, Practice & Mastery fit cleanly on ${entry.name} at 1.5x scale',
        (tester) async {
          tester.view.physicalSize = entry.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          // 1. Learn Screen
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(375, 812),
              builder: (context, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.5)),
                  child: AccentShadowingLearnScreen(
                    level: 10,
                    assetLoader: (_) async => learnJson,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 2. Practice Screen
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(375, 812),
              builder: (context, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.5)),
                  child: AccentShadowingPracticeScreen(
                    level: 10,
                    assetLoader: (_) async => practiceJson,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 3. Mastery Screen
          await di.sl.reset();
          final bloc = MockEliteMasteryBloc();
          final themeCubit = MockThemeCubit();
          final authBloc = MockAuthBloc();
          final sound = MockSoundService();
          final haptic = MockHapticService();
          final tts = MockTtsService();

          when(() => themeCubit.state).thenReturn(
            const ThemeState(themeMode: ThemeMode.light, isMidnight: false),
          );
          when(() => authBloc.state).thenReturn(const AuthState.unknown());
          when(() => sound.stopTts()).thenAnswer((_) async {});
          when(() => sound.stopAudio()).thenAnswer((_) async {});
          when(() => tts.stop()).thenAnswer((_) async {});
          when(() => haptic.isHapticsEnabled).thenReturn(true);
          when(() => haptic.selection()).thenAnswer((_) async {});
          when(() => haptic.light()).thenAnswer((_) async {});
          when(() => haptic.success()).thenAnswer((_) async {});
          when(() => haptic.error()).thenAnswer((_) async {});
          when(() => haptic.warning()).thenAnswer((_) async {});
          when(() => haptic.heavy()).thenAnswer((_) async {});
          when(() => haptic.rhythmicTick()).thenAnswer((_) async {});
          when(() => bloc.state).thenReturn(
            EliteMasteryLoaded(
              gameType: GameSubtype.accentShadowing,
              level: 10,
              quests: [masteryQuest],
              currentIndex: 0,
              livesRemaining: 3,
            ),
          );

          di.sl.registerSingleton<SoundService>(sound);
          di.sl.registerSingleton<HapticService>(haptic);
          di.sl.registerSingleton<TtsService>(tts);

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<EliteMasteryBloc>.value(value: bloc),
                BlocProvider<ThemeCubit>.value(value: themeCubit),
                BlocProvider<AuthBloc>.value(value: authBloc),
              ],
              child: ScreenUtilInit(
                designSize: const Size(375, 812),
                builder: (context, _) => MaterialApp(
                  theme: AppTheme.lightTheme,
                  home: MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: const TextScaler.linear(1.5)),
                    child: const AccentShadowingScreen(level: 10),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 350));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));
          await di.sl.reset();
        },
      );
    }
  });
}
