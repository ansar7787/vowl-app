import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/pages/speed_spelling_learn_screen.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockLocaleService extends Mock implements LocaleService {}

class _FakeAuthEvent extends Fake implements AuthEvent {}

class _FakeAuthState extends Fake implements AuthState {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthBloc mockAuthBloc;
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;
  late _MockTtsService mockTts;
  late _MockLocaleService mockLocale;

  final sampleBatchJson = jsonEncode({
    'gameType': 'speedSpelling',
    'phase': 'learn',
    'batchIndex': 1,
    'levels': '1-10',
    'cefr': 'A2',
    'quests': [
      {
        'id': 'L1_Q1',
        'level': 1,
        'phase': 'learn',
        'cefr': 'A2',
        'word': 'pen',
        'ipa': '/pɛn/',
        'relatedWords': ['pencil', 'open'],
        'difficultyTier': 'Common',
        'spellingRule': 'Short Vowel E',
        'patternGroups': [
          {
            'letters': 'p',
            'sound': '/p/',
            'highlight': false,
            'note': 'Opening /p/',
          },
          {
            'letters': 'e',
            'sound': '/ɛ/',
            'highlight': true,
            'note': 'Short e as in bed',
          },
          {
            'letters': 'n',
            'sound': '/n/',
            'highlight': false,
            'note': 'Closing /n/',
          },
        ],
        'shutterPrompt': {
          'question': 'Which middle vowel spells /ɛ/ in pen?',
          'focusLetters': 'p _ n',
          'choices': ['e', 'a', 'i'],
          'answer': 'e',
        },
        'realLifeContext': 'Sign this receipt with a black pen.',
        'commonTrap': {'wrong': 'pan', 'why': 'Use e for writing pen.'},
        'memoryHook': 'pEn writes lEtters.',
      },
      {
        'id': 'L1_Q2',
        'level': 1,
        'phase': 'learn',
        'cefr': 'A2',
        'word': 'bus',
        'ipa': '/bʌs/',
        'difficultyTier': 'Common',
        'spellingRule': 'Short Vowel U',
        'patternGroups': [
          {
            'letters': 'b',
            'sound': '/b/',
            'highlight': false,
            'note': 'Opening /b/',
          },
          {
            'letters': 'u',
            'sound': '/ʌ/',
            'highlight': true,
            'note': 'Short u',
          },
          {
            'letters': 's',
            'sound': '/s/',
            'highlight': false,
            'note': 'Single s',
          },
        ],
        'shutterPrompt': {
          'question': 'Pick the ending for bus:',
          'focusLetters': 'b _ _',
          'choices': ['us', 'uss'],
          'answer': 'us',
        },
        'realLifeContext': 'Take the morning bus.',
        'commonTrap': {'wrong': 'buss', 'why': 'Single s in bus.'},
        'memoryHook': 'Short city bUs.',
      },
    ],
  });

  setUpAll(() {
    registerFallbackValue(_FakeAuthEvent());
    registerFallbackValue(_FakeAuthState());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();

    mockAuthBloc = _MockAuthBloc();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    mockLocale = _MockLocaleService();

    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(id: 'u1', email: 'u1@vowl.app', displayName: 'Tester'),
      ),
    );
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});

    when(() => mockSound.playClick()).thenAnswer((_) async {});
    when(() => mockSound.playCorrect()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});

    when(() => mockTts.isSpeakingNotifier).thenReturn(ValueNotifier(false));
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(any(), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.positionalArguments.first as String);

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<LocaleService>(mockLocale);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Future<void> pumpLearn(
    WidgetTester tester, {
    required Future<String> Function(String) loader,
    VoidCallback? onComplete,
  }) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: SpeedSpellingLearnScreen(
              level: 1,
              assetLoader: loader,
              onOverrideComplete: onComplete,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows GameShimmerLoading while loading curriculum', (
    tester,
  ) async {
    await pumpLearn(
      tester,
      loader: (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return sampleBatchJson;
      },
    );
    await tester.pump();
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('shows GameErrorView on load failure', (tester) async {
    await pumpLearn(
      tester,
      loader: (_) async => throw Exception('asset missing'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);
  });

  testWidgets('supports sound groups, shutter cover/recall, and navigation', (
    tester,
  ) async {
    var completed = false;
    await pumpLearn(
      tester,
      loader: (_) async => sampleBatchJson,
      onComplete: () => completed = true,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('learn_highlighted_word')), findsOneWidget);
    expect(find.textContaining('pen', findRichText: true), findsWidgets);
    expect(find.text('CEFR A2'), findsOneWidget);
    expect(find.byKey(const Key('learn_word_family_card')), findsOneWidget);
    expect(find.text('pencil'), findsOneWidget);
    expect(
      find.byKey(const Key('learn_word_translate_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('learn_context_translate_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('learn_family_translate_button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('learn_pattern_group_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn_group_note')), findsOneWidget);
    expect(
      find.byKey(const Key('learn_rule_translate_button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('learn_shutter_toggle_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn_shutter_choice_e')), findsOneWidget);
    expect(
      find.byKey(const Key('learn_shutter_translate_button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('learn_shutter_choice_e')));
    await tester.pumpAndSettle();
    expect(find.text('Got it!'), findsOneWidget);

    await tester.tap(find.text('NEXT WORD'));
    await tester.pumpAndSettle();
    expect(find.text('bus'), findsWidgets);

    await tester.tap(find.text('START PRACTICE'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
  });
}
