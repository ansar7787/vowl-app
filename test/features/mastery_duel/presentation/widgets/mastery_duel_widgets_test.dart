import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_bot_profile.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_cubit.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_state.dart';
import 'package:vowl/features/mastery_duel/presentation/pages/mastery_duel_hub_page.dart';
import 'package:vowl/features/mastery_duel/presentation/pages/mastery_duel_page.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_entry_button.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_result_dialog.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockAdService extends Mock implements AdService {}

class _MockTtsService extends Mock implements TtsService {}

class _FakeRepo extends Fake implements MasteryDuelRepository {
  @override
  Future<MasteryDuelHubSnapshot> getHubSnapshot({
    required UserEntity user,
    required String categoryId,
  }) async {
    return const MasteryDuelHubSnapshot(
      categoryId: 'vocabulary',
      games: [
        MasteryDuelGameStatus(
          gameType: GameSubtype.idioms,
          completedLevels: [1, 2, 3],
          tiers: [
            MasteryDuelTier(
              startLevel: 1,
              endLevel: 10,
              completedLevels: [1, 2, 3],
            ),
          ],
          hasCrown: true,
          bestScore: 95,
        ),
        MasteryDuelGameStatus(
          gameType: GameSubtype.flashcards,
          completedLevels: [],
          tiers: [],
          hasCrown: false,
          bestScore: 0,
        ),
      ],
      totalCompletedLevels: 3,
      mixUnlocked: true,
      mixHasCrown: false,
      mixBestScore: 0,
      dailyRewardedWins: 2,
      dailyRewardCap: 5,
      pendingCoins: 0,
    );
  }

  @override
  Future<List<MasteryDuelQuestion>> loadDuelQuestions({
    required UserEntity user,
    required String categoryId,
    GameSubtype? gameType,
    MasteryDuelTier? tier,
    Random? random,
  }) async {
    return const [
      MasteryDuelQuestion(
        id: 'bin_1',
        gameTypeName: 'contextualUsage',
        level: 1,
        prompt: 'Hailstones could _____ the roof.',
        options: ['DAMAGE', 'INJURE'],
        correctIndex: 0,
        explanation: 'Objects take DAMAGE.',
      ),
      MasteryDuelQuestion(
        id: 'mcq_2',
        gameTypeName: 'idioms',
        level: 1,
        prompt: 'After training, it will be a _____.',
        options: ['PIECE OF CAKE', 'HIT THE ROAD', 'BREAK THE ICE', 'COLD FEET'],
        correctIndex: 0,
        explanation: 'Piece of cake means very easy.',
      ),
      MasteryDuelQuestion(
        id: 'mcq_3',
        gameTypeName: 'synonymSearch',
        level: 1,
        prompt: 'Choose synonym for "Big":',
        options: ['Large', 'Tiny', 'Short', 'Slow'],
        correctIndex: 0,
        explanation: 'Large is a synonym.',
      ),
    ];
  }

  @override
  Future<int> getWinStreak(String userId) async => 0;
}

Widget _wrapTestApp(Widget child, AuthBloc authBloc) {
  return BlocProvider<AuthBloc>.value(
    value: authBloc,
    child: ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    ),
  );
}

void main() {
  late _MockAuthBloc authBloc;

  const user = UserEntity(
    id: 'u_test',
    email: 'test@vowl.app',
    displayName: 'TestUser',
    completedLevels: {'idioms': [1, 2, 3]},
  );

  setUp(() {
    authBloc = _MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      AuthState.authenticated(user),
    );
  });

  testWidgets('MasteryDuelEntryButton only renders for vocabulary', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapTestApp(
        const Scaffold(
          body: Column(
            children: [
              MasteryDuelEntryButton(categoryId: 'vocabulary'),
              MasteryDuelEntryButton(categoryId: 'grammar'),
              MasteryDuelEntryButton(categoryId: 'reading'),
            ],
          ),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1v1 Arena'), findsOneWidget);
    expect(find.text('Mastery Duel vs AI'), findsOneWidget);
  });

  testWidgets('MasteryDuelHubPage renders Mix card, game cards, and daily cap', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapTestApp(
        MasteryDuelHubPage(
          categoryId: 'vocabulary',
          repositoryOverride: _FakeRepo(),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All Vocabulary Mix'), findsOneWidget);
    expect(find.text('Shuffles all unlocked games'), findsOneWidget);
    expect(find.text('Ready to play'), findsOneWidget);
    expect(find.text('Best: 95 pts'), findsOneWidget);
    expect(find.text('Completed levels only'), findsOneWidget);
    expect(find.text('2/5 today'), findsOneWidget);
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(find.text('Complete Level 1 to unlock'), findsOneWidget);
    expect(find.text('Play'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('MasteryDuelHubPage renders cleanly at 320dp without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrapTestApp(
        MasteryDuelHubPage(
          categoryId: 'vocabulary',
          repositoryOverride: _FakeRepo(),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vocabulary Mastery'), findsOneWidget);
    expect(find.text('Completed levels only'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MasteryDuelPage renders 2-option binary question and PopScope quit guard', (
    tester,
  ) async {
    final cubit = MasteryDuelCubit(
      repository: _FakeRepo(),
      roundDuration: const Duration(seconds: 10),
      revealDuration: const Duration(milliseconds: 50),
      introDuration: Duration.zero,
    );
    await cubit.startDuel(
      user: user,
      categoryId: 'vocabulary',
      gameTitle: 'Mix',
    );

    await tester.pumpWidget(
      _wrapTestApp(
        MasteryDuelPage(
          categoryId: 'vocabulary',
          gameTitle: 'Mix',
          cubitOverride: cubit,
        ),
        authBloc,
      ),
    );
    await tester.pump();

    expect(find.text('DAMAGE'), findsOneWidget);
    expect(find.text('INJURE'), findsOneWidget);
    expect(find.text('TestUser'), findsOneWidget);

    // Tap quit button -> shows confirmation dialog.
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Leave Match?'), findsOneWidget);

    // Cleanly close cubit and tear down tree so no active round/animation timers remain.
    await cubit.close();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('compact MasteryDuelEntryButton renders without overflow at 320dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrapTestApp(
        const Scaffold(
          body: Row(
            children: [
              Expanded(child: Text('VOCABULARY')),
              MasteryDuelEntryButton(categoryId: 'vocabulary', compact: true),
            ],
          ),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1v1 Duel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MasteryDuelPage FaceOff shows 3-Win Streak Hard Computer hint', (
    tester,
  ) async {
    final cubit = _FixedStateCubit(
      const MasteryDuelFaceOff(
        categoryId: 'vocabulary',
        gameKey: 'idioms',
        gameTitle: 'Idioms',
        botProfile: MasteryDuelBotProfile(
          id: 'computer_hard',
          displayName: 'Computer',
          title: 'Hard',
          accuracy: 0.82,
          minDelayMs: 2000,
          maxDelayMs: 4400,
        ),
        questions: [
          MasteryDuelQuestion(
            id: 'q1',
            gameTypeName: 'idioms',
            level: 1,
            prompt: 'Q1',
            options: ['A', 'B'],
            correctIndex: 0,
            explanation: 'E1',
          ),
        ],
        winStreak: 3,
      ),
    );

    await tester.pumpWidget(
      _wrapTestApp(
        MasteryDuelPage(
          categoryId: 'vocabulary',
          gameTitle: 'Idioms',
          cubitOverride: cubit,
        ),
        authBloc,
      ),
    );
    await tester.pump();

    expect(
      find.text('3-Win Streak • Computer stepped up to Hard'),
      findsOneWidget,
    );
    expect(find.byIcon(LucideIcons.flame), findsOneWidget);

    await cubit.close();
  });

  testWidgets('MasteryDuelResultDialog shows inline green answer, matching Listen/Translate pills, and 2x/+5 Ad on win & loss (hidden for Premium)', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final mockAd = _MockAdService();
    final mockTts = _MockTtsService();
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.isSpeakingNotifier).thenReturn(ValueNotifier<bool>(false));
    await di.sl.reset();
    di.sl.registerSingleton<AdService>(mockAd);
    di.sl.registerSingleton<TtsService>(mockTts);
    addTearDown(() async => di.sl.reset());

    const result = MasteryDuelResult(
      categoryId: 'vocabulary',
      gameKey: 'idioms',
      outcome: MasteryDuelOutcome.win,
      isKnockout: true,
      playerScore: 50,
      botScore: 20,
      playerLives: 3,
      botLives: 0,
      playerTotalTimeMs: 4000,
      botTotalTimeMs: 8000,
      coinsAwarded: 5,
      coinsQueued: 0,
      dailyCapReached: false,
      isNewBest: true,
      earnedCrown: true,
      reviews: [
        MasteryDuelAnswerReview(
          question: MasteryDuelQuestion(
            id: 'm1',
            gameTypeName: 'idioms',
            level: 1,
            prompt: 'After training it is a _____.',
            options: ['piece of cake', 'cold feet'],
            correctIndex: 0,
            explanation: 'Piece of cake means easy.',
          ),
          selectedIndex: 1,
          didTimeout: false,
          isCorrect: false,
        ),
      ],
    );

    const bot = MasteryDuelBotProfile(
      id: 'computer_easy',
      displayName: 'Computer',
      title: 'Easy',
      accuracy: 0.64,
      minDelayMs: 3200,
      maxDelayMs: 6400,
    );

    await tester.pumpWidget(
      _wrapTestApp(
        Scaffold(
          body: MasteryDuelResultDialog(
            result: result,
            botProfile: bot,
            playerName: 'TestUser',
            gameTitle: 'Idioms',
            accentColor: Colors.purple,
            onRematch: () {},
            onDone: () {},
          ),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(LucideIcons.award), findsOneWidget);
    expect(find.byIcon(LucideIcons.crown), findsNothing);
    expect(find.text('2x Bonus (+5 Coins)'), findsOneWidget);
    expect(find.text('Watch Ad for +10 Bonus Coins'), findsNothing);
    expect(find.text('Answer: piece of cake'), findsNothing);
    expect(find.textContaining('piece of cake', findRichText: true), findsOneWidget);
    expect(find.text('Translate'), findsOneWidget);
    expect(find.text('Listen'), findsOneWidget);

    await tester.ensureVisible(find.text('Listen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listen'));
    await tester.pump();
    verify(() => mockTts.speak('After training it is a piece of cake.')).called(1);

    // Loss screen also offers optional +5 Ad for free users.
    const lossResult = MasteryDuelResult(
      categoryId: 'vocabulary',
      gameKey: 'idioms',
      outcome: MasteryDuelOutcome.loss,
      isKnockout: true,
      playerScore: 10,
      botScore: 40,
      playerLives: 0,
      botLives: 2,
      playerTotalTimeMs: 7000,
      botTotalTimeMs: 4000,
      coinsAwarded: 0,
      coinsQueued: 0,
      dailyCapReached: false,
      isNewBest: false,
      earnedCrown: false,
      reviews: [],
    );
    await tester.pumpWidget(
      _wrapTestApp(
        Scaffold(
          body: MasteryDuelResultDialog(
            result: lossResult,
            botProfile: bot,
            playerName: 'TestUser',
            gameTitle: 'Idioms',
            accentColor: Colors.purple,
            onRematch: () {},
            onDone: () {},
          ),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Watch Ad (+5 Coins)'), findsOneWidget);

    const premiumUser = UserEntity(
      id: 'u_prem',
      email: 'p@vowl.app',
      displayName: 'PremUser',
      isPremium: true,
    );
    when(() => authBloc.state).thenReturn(AuthState.authenticated(premiumUser));

    await tester.pumpWidget(
      _wrapTestApp(
        Scaffold(
          body: MasteryDuelResultDialog(
            result: result,
            botProfile: bot,
            playerName: 'PremUser',
            gameTitle: 'Idioms',
            accentColor: Colors.purple,
            onRematch: () {},
            onDone: () {},
          ),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2x Bonus (+5 Coins)'), findsNothing);
    expect(find.text('Watch Ad (+5 Coins)'), findsNothing);
  });
}

class _FixedStateCubit extends Cubit<MasteryDuelState>
    implements MasteryDuelCubit {
  _FixedStateCubit(super.initialState);

  @override
  final ValueNotifier<double> roundProgressNotifier = ValueNotifier(1.0);

  @override
  Future<void> startDuel({
    required UserEntity user,
    required String categoryId,
    required String gameTitle,
    GameSubtype? gameType,
    MasteryDuelTier? tier,
  }) async {}

  @override
  void reportError(String message) {}

  @override
  void skipIntro() {}

  @override
  Future<void> submitAnswer(int optionIndex) async {}

  @override
  Future<void> close() {
    roundProgressNotifier.dispose();
    return super.close();
  }
}
