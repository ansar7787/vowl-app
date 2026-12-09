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
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/progressive_egg_widget.dart';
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
  _FakeRepo({this.mixUnlocked = true});

  final bool mixUnlocked;

  @override
  Future<MasteryDuelHubSnapshot> getHubSnapshot({
    required UserEntity user,
    required String categoryId,
  }) async {
    return MasteryDuelHubSnapshot(
      categoryId: 'vocabulary',
      games: const [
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
      totalCompletedLevels: mixUnlocked ? 3 : 1,
      mixUnlocked: mixUnlocked,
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

  @override
  Future<MasteryDuelResult> recordMatchResult({
    required UserEntity user,
    required MasteryDuelResult rawResult,
    required bool canCreditCoinsOnlineNow,
  }) async => rawResult.copyWith(coinsAwarded: 5, earnedCrown: true);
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

    expect(find.text('1v1 Arena'), findsNothing);
    expect(find.text('Mastery Duel vs AI'), findsNothing);
    expect(find.text('Free'), findsNothing);
    expect(find.text('5 coin win'), findsOneWidget);
    expect(find.text('1/12 modes ready'), findsOneWidget);
    expect(find.text('VS'), findsOneWidget);
    expect(find.text(VowlAssets.opponentDefaultName), findsOneWidget);
    final buddyAvatar = tester.widget<BuddyAvatar>(find.byType(BuddyAvatar));
    expect(buddyAvatar.emotion, 'neutral');
    expect(find.byType(OpponentBuddy), findsOneWidget);
  });

  test('Opponent buddy (Revo) is isolated from user buddy shop and picker maps', () {
    expect(VowlAssets.mascotMap.containsKey('revo'), isFalse);
    expect(VowlAssets.mascotMap.containsKey('vex'), isFalse);
    expect(VowlAssets.mascotMap.containsKey('opponent'), isFalse);
    expect(
      VowlAssets.mascotNames.values.map((n) => n.toLowerCase()),
      isNot(contains('revo')),
    );
    expect(VowlAssets.mascotPrices.containsKey('revo'), isFalse);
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
    expect(find.byType(VowlCoinIcon), findsNWidgets(2));
    expect(find.text('Complete Level 1 to unlock'), findsOneWidget);
    expect(find.text('Unlock'), findsOneWidget);
    expect(find.text('Play'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('MasteryDuelHubPage tapping locked cards opens unlock guidance', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapTestApp(
        MasteryDuelHubPage(
          categoryId: 'vocabulary',
          repositoryOverride: _FakeRepo(mixUnlocked: false),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    // Tapping locked game card opens game unlock sheet.
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(find.text('Unlock FLASHCARDS Duel'), findsOneWidget);
    expect(
      find.text(
        'Complete Level 1 of FLASHCARDS to unlock 1v1 duels against Revo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Go to Level 1'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Tapping locked Mix card opens Mix unlock sheet.
    await tester.tap(find.text('All Vocabulary Mix'));
    await tester.pumpAndSettle();

    expect(find.text('Unlock All Vocabulary Mix'), findsOneWidget);
    expect(find.text('Play FLASHCARDS'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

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
    expect(find.text('Ollie'), findsOneWidget);
    expect(find.text('TestUser'), findsNothing);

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

  testWidgets('full MasteryDuelEntryButton renders locked and unlocked without overflow at 320dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const lockedUser = UserEntity(
      id: 'u_locked',
      email: 'locked@vowl.app',
      displayName: 'LockedUser',
      completedLevels: {},
    );
    when(() => authBloc.state).thenReturn(AuthState.authenticated(lockedUser));

    await tester.pumpWidget(
      _wrapTestApp(
        const Scaffold(
          body: MasteryDuelEntryButton(categoryId: 'vocabulary'),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Complete 1 level to unlock'), findsOneWidget);
    expect(find.text('5 coin win'), findsOneWidget);
    expect(tester.takeException(), isNull);

    when(() => authBloc.state).thenReturn(AuthState.authenticated(user));
    await tester.pumpWidget(
      _wrapTestApp(
        const Scaffold(
          body: MasteryDuelEntryButton(categoryId: 'vocabulary'),
        ),
        authBloc,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1/12 modes ready'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MasteryDuelPage FaceOff shows 3-Win Streak Hard Revo hint and countdown', (
    tester,
  ) async {
    final cubit = _FixedStateCubit(
      const MasteryDuelFaceOff(
        categoryId: 'vocabulary',
        gameKey: 'idioms',
        gameTitle: 'Idioms',
        botProfile: MasteryDuelBotProfile(
          id: 'computer_hard',
          displayName: 'Revo',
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
        countdownSeconds: 3,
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
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('3-Win Streak • Revo stepped up to Hard'),
      findsOneWidget,
    );
    expect(find.text('Starting in 3...'), findsOneWidget);
    expect(find.byType(BuddyAvatar), findsOneWidget);
    expect(find.byType(OpponentBuddy), findsOneWidget);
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
      displayName: 'Revo',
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
            gameTitle: 'Idioms',
            accentColor: Colors.purple,
            onRematch: () {},
            onDone: () {},
          ),
        ),
        authBloc,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('VICTORY'), findsNothing);
    expect(find.text('DEFEAT'), findsNothing);
    expect(find.byIcon(LucideIcons.crown), findsNothing);
    expect(find.text('You Win!'), findsOneWidget);
    expect(find.text('NEW BEST!'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Play Again'), findsOneWidget);
    expect(
      tester.widget<BuddyAvatar>(find.byType(BuddyAvatar)).emotion,
      'happy',
    );
    expect(
      tester.widget<OpponentBuddy>(find.byType(OpponentBuddy)).mood,
      OpponentMood.loss,
    );
    expect(find.text('2x Bonus (+5 Coins)'), findsOneWidget);
    expect(find.text('Watch Ad for +10 Bonus Coins'), findsNothing);
    expect(find.text('Answer: piece of cake'), findsNothing);
    expect(find.textContaining('piece of cake', findRichText: true), findsOneWidget);
    expect(find.text('Translate'), findsOneWidget);
    expect(find.text('Listen'), findsOneWidget);

    await tester.ensureVisible(find.text('Listen'));
    await tester.pump();
    await tester.tap(find.text('Listen'));
    await tester.pump();
    verify(() => mockTts.speak('After training it is a piece of cake.')).called(1);

    // Loss screen: Opponent happy (win), User buddy sad, distinct Defeat UI + +5 Ad.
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
            gameTitle: 'Idioms',
            accentColor: Colors.purple,
            onRematch: () {},
            onDone: () {},
          ),
        ),
        authBloc,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('DEFEAT'), findsNothing);
    expect(find.text('Revo Wins!'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Rematch'), findsOneWidget);
    expect(
      tester.widget<BuddyAvatar>(find.byType(BuddyAvatar)).emotion,
      'sad',
    );
    expect(
      tester.widget<OpponentBuddy>(find.byType(OpponentBuddy)).mood,
      OpponentMood.win,
    );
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
            gameTitle: 'Idioms',
            accentColor: Colors.purple,
            onRematch: () {},
            onDone: () {},
          ),
        ),
        authBloc,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('2x Bonus (+5 Coins)'), findsNothing);
    expect(find.text('Watch Ad (+5 Coins)'), findsNothing);
  });

  testWidgets('MasteryDuelPage auto-hatches egg on game over and opens ResultDialog', (
    tester,
  ) async {
    final cubit = MasteryDuelCubit(
      repository: _FakeRepo(),
      roundDuration: const Duration(seconds: 10),
      revealDuration: const Duration(milliseconds: 20),
      introDuration: Duration.zero,
    );
    await cubit.startDuel(
      user: user,
      categoryId: 'vocabulary',
      gameTitle: 'Idioms',
      gameType: GameSubtype.idioms,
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

    // Finish all 3 rounds so match ends.
    for (int i = 0; i < 3; i++) {
      await cubit.submitAnswer(0);
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pump();

    // Automatic egg hatch starts immediately without user tap.
    expect(find.byType(ProgressiveEggWidget), findsOneWidget);
    expect(find.text('Tap anywhere to skip'), findsOneWidget);

    // Tap to skip jumps directly to ResultDialog.
    await tester.tap(find.text('Tap anywhere to skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(MasteryDuelResultDialog), findsOneWidget);

    await cubit.close();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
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
