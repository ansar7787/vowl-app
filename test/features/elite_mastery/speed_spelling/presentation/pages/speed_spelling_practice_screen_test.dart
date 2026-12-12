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
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/pages/speed_spelling_practice_screen.dart';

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

  final samplePracticeJson = jsonEncode({
    'gameType': 'speedSpelling',
    'phase': 'practice',
    'batchIndex': 1,
    'levels': '1-10',
    'cefr': 'A2',
    'quests': [
      {
        'id': 'P1_Q1',
        'level': 1,
        'phase': 'practice',
        'cefr': 'A2',
        'word': 'pen',
        'ipa': '/pɛn/',
        'difficultyTier': 'Common',
        'spellingRule': 'Short Vowel E',
        'contextSentence': 'Sign your name with a black ____.',
        'soundBeats': [
          {
            'beatAudio': 'p',
            'targetChunk': 'p',
            'soundExample': 'park',
            'note': 'Opening /p/',
          },
          {
            'beatAudio': 'eh',
            'targetChunk': 'e',
            'soundExample': 'bed',
            'note': 'Use e, not a',
          },
          {
            'beatAudio': 'n',
            'targetChunk': 'n',
            'soundExample': 'nice',
            'note': 'Closing /n/',
          },
        ],
        'chunkPool': ['p', 'a', 'n', 'e'],
        'hint': 'Short vowel matches bed.',
        'explanation': 'Short /ɛ/ is spelled e in pen.',
        'realLifeTip': 'Used at banks and offices.',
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
    when(() => mockHaptic.error()).thenAnswer((_) async {});

    when(() => mockSound.playClick()).thenAnswer((_) async {});
    when(() => mockSound.playCorrect()).thenAnswer((_) async {});
    when(() => mockSound.playWrong()).thenAnswer((_) async {});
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

  Future<void> pumpPractice(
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
            home: SpeedSpellingPracticeScreen(
              level: 1,
              assetLoader: loader,
              onOverrideComplete: onComplete,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders GameShimmerLoading while loading', (tester) async {
    await pumpPractice(
      tester,
      loader: (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return samplePracticeJson;
      },
    );
    await tester.pump();
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('renders GameErrorView when loading fails', (tester) async {
    await pumpPractice(tester, loader: (_) async => throw Exception('boom'));
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);
  });

  testWidgets('snaps sound chunks, coaches wrong beat, and advances on fix', (
    tester,
  ) async {
    var completed = false;
    await pumpPractice(
      tester,
      loader: (_) async => samplePracticeJson,
      onComplete: () => completed = true,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('practice_sound_beat_rail')), findsOneWidget);
    expect(find.byKey(const Key('practice_chunk_pool')), findsOneWidget);
    expect(
      find.byKey(const Key('practice_beat_anchor_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('practice_sentence_translate_button')),
      findsOneWidget,
    );
    expect(find.text('1.0x'), findsOneWidget);

    await tester.tap(find.byKey(const Key('practice_speed_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('0.7x'), findsOneWidget);

    // Hint toggles banner
    await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practice_hint_banner')), findsOneWidget);
    expect(
      find.byKey(const Key('practice_hint_translate_button')),
      findsOneWidget,
    );

    // Snap p, wrong 'a', n -> CHECK WORD
    await tester.ensureVisible(find.byKey(const Key('practice_chunk_tile_0')));
    await tester.tap(find.byKey(const Key('practice_chunk_tile_0')));
    await tester.tap(find.byKey(const Key('practice_chunk_tile_1')));
    await tester.ensureVisible(find.byKey(const Key('practice_chunk_tile_2')));
    await tester.tap(find.byKey(const Key('practice_chunk_tile_2')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('CHECK WORD'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practice_coaching_banner')), findsOneWidget);
    expect(
      find.byKey(const Key('practice_coaching_translate_button')),
      findsOneWidget,
    );

    // Fix middle beat with 'e' -> CHECK WORD -> START MASTERY
    await tester.ensureVisible(find.byKey(const Key('practice_chunk_tile_3')));
    await tester.tap(find.byKey(const Key('practice_chunk_tile_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CHECK WORD'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('practice_explanation_card')), findsOneWidget);
    expect(
      find.byKey(const Key('practice_explanation_translate_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('practice_hear_sentence_button')),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const Key('practice_hear_sentence_button')),
    );
    await tester.tap(find.byKey(const Key('practice_hear_sentence_button')));
    await tester.pump();
    expect(find.textContaining('pen', findRichText: true), findsWidgets);
    await tester.tap(find.text('START MASTERY'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
  });
}
