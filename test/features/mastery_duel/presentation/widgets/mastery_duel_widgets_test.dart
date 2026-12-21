import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/progressive_egg_widget.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_bot_profile.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_cubit.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_state.dart';
import 'package:vowl/features/mastery_duel/presentation/pages/mastery_duel_page.dart';
import 'package:vowl/features/mastery_duel/presentation/widgets/mastery_duel_result_dialog.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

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
