import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/data/services/asset_quest_service.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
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
import 'package:vowl/features/auth/domain/usecases/award_badge.dart';
import 'package:vowl/features/auth/domain/usecases/update_category_stats.dart';
import 'package:vowl/features/auth/domain/usecases/update_unlocked_level.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_coins.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_rewards.dart';
import 'package:vowl/features/auth/domain/usecases/use_hint.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_mastery_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_double_lock_board.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_mastery_feedback.dart';
import 'package:vowl/features/vocabulary/data/models/vocabulary_quest_model.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/domain/repositories/vocabulary_repository.dart';
import 'package:vowl/features/vocabulary/domain/usecases/get_vocabulary_quests.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';

class _AssetCollocationsRepository implements VocabularyRepository {
  final AssetQuestService assetQuestService;

  _AssetCollocationsRepository(this.assetQuestService);

  @override
  Future<Either<Failure, List<VocabularyQuest>>> getVocabularyQuests(
    String gameType,
    int level,
  ) async {
    try {
      final rawList = await assetQuestService.getQuests(gameType, level);
      final parsed = rawList
          .map(
            (json) => VocabularyQuestModel.fromJson(
              json,
              (json['id'] ?? '').toString(),
            ),
          )
          .toList();
      return Right(parsed);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class _MockUpdateUserCoins extends Mock implements UpdateUserCoins {}

class _MockUpdateUserRewards extends Mock implements UpdateUserRewards {}

class _MockUpdateCategoryStats extends Mock implements UpdateCategoryStats {}

class _MockUpdateUnlockedLevel extends Mock implements UpdateUnlockedLevel {}

class _MockAwardBadge extends Mock implements AwardBadge {}

class _MockUseHint extends Mock implements UseHint {}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late VocabularyBloc realBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_collocations': true,
    });
    await di.sl.reset();

    final mockHaptic = _MockHapticService();
    final mockSound = _MockSoundService();
    final mockTts = _MockTtsService();
    final mockAudio = _MockAudioRecordingService();
    final mockSpeech = _MockSpeechService();
    final mockLocale = _MockLocaleService();
    final mockLogger = _MockAppLogger();
    final mockAnalytics = _MockAnalyticsService();
    final mockAd = _MockAdService();
    final mockNetwork = _MockNetworkInfo();

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.heavy()).thenAnswer((_) async {});

    when(() => mockSound.playCorrect()).thenAnswer((_) async {});
    when(
      () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSound.playWrong()).thenAnswer((_) async {});
    when(() => mockSound.playTts(any())).thenAnswer((_) async {});
    when(() => mockSound.stopTts()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(() => mockSound.playHint()).thenAnswer((_) async {});
    when(() => mockSound.playClick()).thenAnswer((_) async {});
    when(() => mockSound.playLevelComplete()).thenAnswer((_) async {});
    when(() => mockSound.playFile(any())).thenAnswer((_) async {});

    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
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

    when(() => mockAudio.hasPermission()).thenAnswer((_) async => true);
    when(() => mockAudio.isRecording).thenReturn(false);
    when(() => mockSpeech.isListening).thenReturn(false);
    when(() => mockSpeech.isPlaying).thenReturn(false);
    when(() => mockNetwork.isConnected).thenAnswer((_) async => true);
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
    di.sl.registerSingleton<NetworkInfo>(mockNetwork);

    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          displayName: 'Learner',
          hintCount: 3,
        ),
      ),
    );
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(
      () => mockEconomyBloc.stream,
    ).thenAnswer((_) => const Stream<EconomyState>.empty());

    final repo = _AssetCollocationsRepository(AssetQuestService());
    realBloc = VocabularyBloc(
      getQuests: GetVocabularyQuests(repo),
      updateUserCoins: _MockUpdateUserCoins(),
      updateUserRewards: _MockUpdateUserRewards(),
      updateCategoryStats: _MockUpdateCategoryStats(),
      updateUnlockedLevel: _MockUpdateUnlockedLevel(),
      awardBadge: _MockAwardBadge(),
      soundService: mockSound,
      hapticService: mockHaptic,
      useHint: _MockUseHint(),
      networkInfo: mockNetwork,
    );
  });

  tearDown(() async {
    await realBloc.close();
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  testWidgets(
    'Real VocabularyBloc + AssetQuestService runs Level 1 Mastery cleanly end-to-end',
    (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<VocabularyBloc>.value(value: realBloc),
            BlocProvider<AuthBloc>.value(value: mockAuthBloc),
            BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (context, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: const CollocationsMasteryScreen(level: 1),
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        if (realBloc.state is! VocabularyLoaded) {
          await realBloc.stream.firstWhere((s) => s is VocabularyLoaded);
        }
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final loaded = realBloc.state as VocabularyLoaded;
      expect(loaded.quests.length, 3);
      expect(loaded.currentQuest.id, 'VOC_COLLOCATIONS_L1_MASTERY_Q1');

      expect(tester.takeException(), isNull);
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(CollocationDoubleLockBoard),
          matching: find.byType(Text),
        ),
      )) {
        expect(text.overflow, isNot(TextOverflow.ellipsis));
      }

      // Lock both pairs from real collocations_mastery_1_10.json Level 1 Quest 1
      for (final word in ['heavy', 'traffic', 'brush', 'your teeth']) {
        final finder = find.text(word);
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await tester.pump(const Duration(milliseconds: 260));
      }
      expect(find.text('Streak x2'), findsOneWidget);
      await tester.runAsync(() async {
        final s = realBloc.state;
        if (s is! VocabularyLoaded || s.answerStatus != AnswerStatus.correct) {
          await realBloc.stream
              .firstWhere(
                (st) =>
                    st is VocabularyLoaded &&
                    st.answerStatus == AnswerStatus.correct,
              )
              .timeout(const Duration(seconds: 2));
        }
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        (realBloc.state as VocabularyLoaded).answerStatus,
        AnswerStatus.correct,
      );
      expect(find.byType(GameFeedbackCard), findsOneWidget);
      expect(find.byType(CollocationMasteryFeedback), findsOneWidget);

      // Advance to Quest 2 via CONTINUE button
      final continueFinder = find.text('CONTINUE');
      await tester.ensureVisible(continueFinder);
      await tester.pump();
      await tester.tap(continueFinder);
      await tester.runAsync(() async {
        final s = realBloc.state;
        if (s is! VocabularyLoaded || s.currentIndex != 1) {
          await realBloc.stream
              .firstWhere(
                (st) => st is VocabularyLoaded && st.currentIndex == 1,
              )
              .timeout(const Duration(seconds: 2));
        }
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final nextState = realBloc.state as VocabularyLoaded;
      expect(nextState.currentIndex, 1);
      expect(nextState.currentQuest.id, 'VOC_COLLOCATIONS_L1_MASTERY_Q2');
    },
  );
}
