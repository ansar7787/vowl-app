import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/analytics_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/audio_recording_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_learn_screen.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_mastery_screen.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_practice_screen.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';

class _MockVocabularyBloc extends MockBloc<VocabularyEvent, VocabularyState>
    implements VocabularyBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockAudioRecordingService extends Mock
    implements AudioRecordingService {}

class _MockSpeechService extends Mock implements SpeechService {}

class _MockLocaleService extends Mock implements LocaleService {}

class _MockAppLogger extends Mock implements AppLogger {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockAdService extends Mock implements AdService {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _FakeVocabularyEvent extends Fake implements VocabularyEvent {}

class _FakeVocabularyState extends Fake implements VocabularyState {}

class _FakeEconomyEvent extends Fake implements EconomyEvent {}

class _FakeEconomyState extends Fake implements EconomyState {}

class _TestAssetBundle extends CachingAssetBundle {
  final Map<String, String> assets;
  _TestAssetBundle(this.assets);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final override = assets[key];
    if (override != null) return override;
    final diskFile = File(key);
    if (diskFile.existsSync()) return diskFile.readAsStringSync();
    return '';
  }

  @override
  Future<ByteData> load(String key) async {
    final override = assets[key];
    if (override != null) {
      return ByteData.sublistView(Uint8List.fromList(utf8.encode(override)));
    }
    final diskFile = File(key);
    if (diskFile.existsSync()) {
      return ByteData.sublistView(diskFile.readAsBytesSync());
    }
    return ByteData(0);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockVocabularyBloc mockVocabularyBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;
  late _MockTtsService mockTts;
  late _MockAudioRecordingService mockAudio;
  late _MockSpeechService mockSpeech;
  late _MockLocaleService mockLocale;
  late _MockAppLogger mockLogger;
  late _MockAnalyticsService mockAnalytics;
  late _MockAdService mockAd;
  late _MockNetworkInfo mockNet;
  late StreamController<VocabularyState> streamController;

  const quest1 = VocabularyQuest(
    id: 'VOC_ANTONYMSEARCH_L1_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.antonymSearch,
    instruction: 'Match opposite pairs.',
    difficulty: 1,
    word: 'GENEROUS',
    correctAnswer: 'STINGY',
    synonyms: ['GENEROUS', 'HERE', 'RIGHT'],
    antonyms: ['STINGY', 'THERE', 'LEFT'],
    options: ['KIND', 'STINGY', 'FRUGAL', 'POLITE'],
    definition: "'Generous' gives freely; 'stingy' refuses to share.",
  );

  setUpAll(() {
    registerFallbackValue(_FakeVocabularyEvent());
    registerFallbackValue(_FakeVocabularyState());
    registerFallbackValue(_FakeEconomyEvent());
    registerFallbackValue(_FakeEconomyState());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_antonymSearch': true,
    });
    await di.sl.reset();

    mockVocabularyBloc = _MockVocabularyBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    mockAudio = _MockAudioRecordingService();
    mockSpeech = _MockSpeechService();
    mockLocale = _MockLocaleService();
    mockLogger = _MockAppLogger();
    mockAnalytics = _MockAnalyticsService();
    mockAd = _MockAdService();
    mockNet = _MockNetworkInfo();
    streamController = StreamController<VocabularyState>.broadcast();

    const loaded = VocabularyLoaded(
      quests: [quest1],
      currentIndex: 0,
      livesRemaining: 3,
    );
    when(() => mockVocabularyBloc.state).thenReturn(loaded);
    whenListen(
      mockVocabularyBloc,
      streamController.stream,
      initialState: loaded,
    );

    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(id: 'u1', email: 'u1@vowl.app', hintCount: 3),
      ),
    );
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockSound.stopTts()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(() => mockSound.playClick()).thenAnswer((_) async {});
    when(() => mockSound.playHint()).thenAnswer((_) async {});
    when(
      () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSound.playSoftWrong()).thenAnswer((_) async {});
    when(() => mockSound.playWrong()).thenAnswer((_) async {});
    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(() => mockAudio.dispose()).thenAnswer((_) async {});
    when(() => mockSpeech.isListening).thenReturn(false);
    when(() => mockSpeech.isPlaying).thenReturn(false);
    when(() => mockNet.isConnected).thenAnswer((_) async => true);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<AudioRecordingService>(mockAudio);
    di.sl.registerSingleton<SpeechService>(mockSpeech);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<AppLogger>(mockLogger);
    di.sl.registerSingleton<AnalyticsService>(mockAnalytics);
    di.sl.registerSingleton<AdService>(mockAd);
    di.sl.registerSingleton<NetworkInfo>(mockNet);
  });

  tearDown(() async {
    await streamController.close();
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  final viewports = <String, Size>{
    'small_320x568': const Size(320, 568),
    'standard_390x844': const Size(390, 844),
    'large_430x932': const Size(430, 932),
  };

  for (final entry in viewports.entries) {
    testWidgets(
      'Learn, Practice, and Mastery render with zero overflow on ${entry.key} at 1.6x text scale',
      (tester) async {
        tester.view.physicalSize = Size(
          entry.value.width * 2,
          entry.value.height * 2,
        );
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final bundle = _TestAssetBundle({
          'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json': File(
            'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json',
          ).readAsStringSync(),
          'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json': File(
            'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
          ).readAsStringSync(),
        });

        Widget wrapViewport(Widget screen) => DefaultAssetBundle(
          bundle: bundle,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
              BlocProvider<AuthBloc>.value(value: mockAuthBloc),
              BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
            ],
            child: ScreenUtilInit(
              designSize: entry.value,
              minTextAdapt: true,
              builder: (context, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.6)),
                  child: screen,
                ),
              ),
            ),
          ),
        );

        // 1. Learn screen
        await tester.pumpWidget(
          wrapViewport(const AntonymSearchLearnScreen(level: 1)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 2. Practice screen
        await tester.pumpWidget(
          wrapViewport(const AntonymSearchPracticeScreen(level: 1)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 3. Mastery screen
        await tester.pumpWidget(
          wrapViewport(const AntonymSearchMasteryScreen(level: 1)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        // Verify 48dp minimum touch target on Mastery board tiles
        final tileFinder = find.ancestor(
          of: find.text('GENEROUS'),
          matching: find.byType(Container),
        );
        expect(
          tester.getSize(tileFinder.first).height,
          greaterThanOrEqualTo(48.0),
        );
      },
    );
  }
}
