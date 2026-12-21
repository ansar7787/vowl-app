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
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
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
import 'package:vowl/features/mastery_duel/presentation/pages/mastery_duel_hub_page.dart';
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
      categoryId: categoryId,
      games: const [
        MasteryDuelGameStatus(
          gameType: GameSubtype.idioms,
          completedLevels: [1, 2, 3],
          tiers: [
            MasteryDuelTier(startLevel: 1, endLevel: 10, completedLevels: [1, 2, 3]),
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
  }) async => const [];

  @override
  Future<int> getWinStreak(String userId) async => 0;
}

Widget _wrapApp(Widget child, AuthBloc authBloc, {ThemeData? theme}) {
  return BlocProvider<AuthBloc>.value(
    value: authBloc,
    child: ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: child,
      ),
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
    when(() => authBloc.state).thenReturn(AuthState.authenticated(user));
  });

  group('MasteryDuelEntryButton', () {
    testWidgets('renders only for vocabulary and elite_mastery with Revo stage', (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          const Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  MasteryDuelEntryButton(categoryId: 'vocabulary'),
                  MasteryDuelEntryButton(categoryId: 'elite_mastery'),
                  MasteryDuelEntryButton(categoryId: 'grammar'),
                  MasteryDuelEntryButton(categoryId: 'reading'),
                ],
              ),
            ),
          ),
          authBloc,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+5 coins'), findsNWidgets(2));
      expect(find.text('1/12 modes ready'), findsOneWidget);
      expect(find.text('Complete 1 level to unlock'), findsOneWidget);
      expect(find.text('VS'), findsNWidgets(2));
      expect(find.text(VowlAssets.opponentDefaultName), findsNWidgets(2));
      expect(find.byType(BuddyAvatar), findsNWidgets(2));
      expect(find.byType(OpponentBuddy), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('compact and embedded variants render without overflow at 320dp', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapApp(
          const Scaffold(
            body: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('VOCABULARY')),
                    MasteryDuelEntryButton(categoryId: 'vocabulary', compact: true),
                  ],
                ),
                MasteryDuelEntryButton(categoryId: 'vocabulary', embedded: true),
              ],
            ),
          ),
          authBloc,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1v1 Duel'), findsOneWidget);
      expect(find.text('1/12 modes ready'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('MasteryDuelHubPage', () {
    testWidgets('renders Hero Mix, game list, daily cap, and Elite Mastery title', (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          MasteryDuelHubPage(categoryId: 'vocabulary', repositoryOverride: _FakeRepo()),
          authBloc,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vocabulary Mastery'), findsOneWidget);
      expect(find.text('Completed levels only'), findsOneWidget);
      expect(find.text('2/5 today'), findsOneWidget);
      expect(find.text('All Vocabulary Mix'), findsOneWidget);
      expect(find.text('Shuffles all unlocked games'), findsOneWidget);
      expect(find.text('Ready to play'), findsOneWidget);
      expect(find.text('Best: 95 pts'), findsOneWidget);
      expect(find.text('GAMES (1/2 UNLOCKED)'), findsOneWidget);
      expect(find.text('Unlock'), findsOneWidget);
      expect(find.text('Play'), findsNWidgets(2));
      expect(find.byType(VowlCoinIcon), findsNWidgets(2));

      await tester.pumpWidget(
        _wrapApp(
          MasteryDuelHubPage(categoryId: 'elitemastery', repositoryOverride: _FakeRepo()),
          authBloc,
          theme: AppTheme.midnightTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Elite Mastery Duel'), findsOneWidget);
      expect(find.text('Elite Mastery Mastery'), findsNothing);
      expect(find.text('All Elite Mastery Mix'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping locked game & Mix opens unlock guidance sheets at 320dp', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapApp(
          MasteryDuelHubPage(categoryId: 'vocabulary', repositoryOverride: _FakeRepo(mixUnlocked: false)),
          authBloc,
          theme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Unlock FLASHCARDS Duel'), findsOneWidget);
      expect(find.text('Go to Level 1'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, 250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Vocabulary Mix'));
      await tester.pumpAndSettle();
      expect(find.text('Unlock All Vocabulary Mix'), findsOneWidget);
      expect(find.text('Play FLASHCARDS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('MasteryDuelResultDialog', () {
    testWidgets('shows inline green answer, Listen/Translate, win/loss/premium ad rules, white Elite CTA', (tester) async {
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

      const winResult = MasteryDuelResult(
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
        _wrapApp(
          Scaffold(
            body: MasteryDuelResultDialog(
              result: winResult,
              botProfile: bot,
              gameTitle: 'Idioms',
              accentColor: CategoryColors.eliteMastery,
              onRematch: () {},
              onDone: () {},
            ),
          ),
          authBloc,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byIcon(LucideIcons.crown), findsNothing);
      expect(find.text('You Win!'), findsOneWidget);
      expect(find.text('NEW BEST!'), findsOneWidget);
      expect(find.text('MASTERED'), findsOneWidget);
      expect(find.text('2x Bonus (+5 Coins)'), findsOneWidget);
      expect(find.textContaining('piece of cake', findRichText: true), findsOneWidget);
      expect(find.text('Translate'), findsOneWidget);
      expect(find.text('Listen'), findsOneWidget);

      final playAgainText = tester.widget<Text>(find.text('Play Again'));
      expect(playAgainText.style?.color, Colors.white);

      await tester.ensureVisible(find.text('Listen'));
      await tester.pump();
      await tester.tap(find.text('Listen'));
      await tester.pump();
      verify(() => mockTts.speak('After training it is a piece of cake.')).called(1);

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
        _wrapApp(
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

      expect(find.text('Revo Wins!'), findsOneWidget);
      expect(find.text('Rematch'), findsOneWidget);
      expect(find.text('Watch Ad (+5 Coins)'), findsOneWidget);

      const premiumUser = UserEntity(
        id: 'u_prem',
        email: 'p@vowl.app',
        displayName: 'PremUser',
        isPremium: true,
      );
      when(() => authBloc.state).thenReturn(AuthState.authenticated(premiumUser));

      await tester.pumpWidget(
        _wrapApp(
          Scaffold(
            body: MasteryDuelResultDialog(
              result: winResult,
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
      expect(tester.takeException(), isNull);
    });
  });
}
