import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';
import 'package:vowl/features/arena/presentation/bloc/arena_duel_state.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_tile.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rematch_overlay.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_dialog.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_round_strip.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_mcq_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_rapid_judge_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_sentence_build_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_speed_spell_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_spot_error_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_type_duel_mechanic.dart';
import 'package:vowl/features/arena/presentation/widgets/mechanics/arena_word_snap_mechanic.dart';

Widget _wrap(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(393, 852),
    builder: (_, _) => MaterialApp(
      home: Scaffold(body: SafeArea(child: child)),
    ),
  );
}

void main() {
  const baseState = ArenaDuelState(
    currentQuestionIndex: 0,
    myScore: 120,
    rivalScore: 90,
    timeRemaining: 15,
  );

  group('7 Independent Arena Mechanic Widgets', () {
    testWidgets('ArenaWordSnapMechanic places, undoes, clears, and submits', (
      tester,
    ) async {
      String? submitted;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.wordSnap,
        id: 'WS_T1',
        prompt: 'Unscramble: word for happy',
        correctAnswer: 'glad',
        scrambledLetters: 'DLGA',
        hint: '4 letters',
        explanation: 'Glad means happy.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaWordSnapMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onSubmitWord: (w) => submitted = w,
          ),
        ),
      );

      // Tap D then clear all
      await tester.tap(find.text('D').first);
      await tester.pump();
      expect(find.text('Clear All'), findsOneWidget);
      await tester.tap(find.text('Clear All'));
      await tester.pump();
      expect(find.text('Clear All'), findsNothing);

      // Place wrong order D-L-A-G first -> must NOT auto-submit, shows Submit Answer
      for (final ch in ['D', 'L', 'A', 'G']) {
        await tester.tap(find.text(ch).last);
        await tester.pump();
      }
      expect(submitted, isNull);
      expect(find.text('Submit Answer'), findsOneWidget);

      // Clear & place all 4 letters in right order G-L-A-D -> auto-submits!
      await tester.tap(find.text('Clear All'));
      await tester.pump();
      for (final ch in ['G', 'L', 'A', 'D']) {
        await tester.tap(find.text(ch).last);
        await tester.pump();
      }
      expect(submitted, 'GLAD');
    });

    testWidgets('ArenaTypeDuelMechanic shows rival typing progress & submits', (
      tester,
    ) async {
      String? submitted;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.typeDuel,
        id: 'TD_T1',
        prompt: 'A feeling of great triumph',
        correctAnswer: 'victory',
        letterCount: 7,
        explanation: 'Victory.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaTypeDuelMechanic(
            challenge: challenge,
            state: baseState.copyWith(rivalCharactersTyped: 4),
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onTextChanged: (_) {},
            onSubmitWord: (w) => submitted = w,
          ),
        ),
      );

      expect(find.text('4/7'), findsOneWidget);
      expect(find.text('Starts with V · 7 letters'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      // Typing a wrong guess allows manual submission or backspace correction
      for (final ch in ['w', 'i', 'n']) {
        await tester.tap(find.byKey(Key('arena_key_$ch')));
        await tester.pump();
      }
      expect(submitted, isNull);
      await tester.tap(find.text('Submit Word'));
      await tester.pump();
      expect(submitted, 'win');

      // Answered state hides in-app keyboard cleanly
      await tester.pumpWidget(
        _wrap(
          ArenaTypeDuelMechanic(
            challenge: challenge,
            state: baseState.copyWith(isAnswered: true, isCorrect: false),
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onTextChanged: (_) {},
            onSubmitWord: (_) {},
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('arena_key_backspace')), findsNothing);
    });

    testWidgets('ArenaTypeDuelMechanic auto-submits exact match & fits compact phone height with keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? submitted;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(393, 852),
          minTextAdapt: true,
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 430,
                child: ArenaTypeDuelMechanic(
                  challenge: const ArenaChallenge(
                    mechanic: ArenaMechanicType.typeDuel,
                    id: 'TD_COMPACT',
                    prompt: 'A feeling of great triumph and achievement',
                    correctAnswer: 'victory',
                    letterCount: 7,
                    explanation: 'Victory.',
                  ),
                  state: baseState.copyWith(rivalCharactersTyped: 3),
                  isDark: false,
                  isMidnight: false,
                  borderColor: AppColors.slate200,
                  textPrimary: AppColors.slate900,
                  textSecondary: AppColors.slate500,
                  onTextChanged: (_) {},
                  onSubmitWord: (w) => submitted = w,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('arena_key_backspace')), findsOneWidget);
      final keyboardBox = tester.getRect(find.byKey(const Key('arena_key_backspace')));
      expect(keyboardBox.bottom, lessThanOrEqualTo(430));

      for (final ch in ['v', 'i', 'c', 't', 'o', 'r', 'y']) {
        await tester.tap(find.byKey(Key('arena_key_$ch')));
        await tester.pump();
      }
      expect(submitted, 'victory');
    });

    testWidgets('ArenaTypeDuelMechanic lets player tap any letter slot to fix a middle typo', (
      tester,
    ) async {
      String? submitted;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.typeDuel,
        id: 'TD_SLOT_EDIT',
        prompt: 'Opposite of defeat',
        correctAnswer: 'win',
        letterCount: 3,
        explanation: 'Win.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaTypeDuelMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onTextChanged: (_) {},
            onSubmitWord: (w) => submitted = w,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('arena_key_w')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_o'))); // typo at slot 1
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_n')));
      await tester.pump();
      expect(submitted, isNull);

      // Jump straight to middle slot 1 and fix 'o' -> 'i' without deleting slot 2!
      await tester.tap(find.byKey(const Key('type_duel_slot_1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_i')));
      await tester.pump();
      expect(submitted, 'win');
    });

    testWidgets('ArenaTypeDuelMechanic auto-submits shorter acceptedSpelling and ignores gapped drafts', (
      tester,
    ) async {
      String? submitted;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.typeDuel,
        id: 'TD_ALT_SPELL',
        prompt: 'Hue or shade',
        correctAnswer: 'colour',
        acceptedSpellings: ['color'],
        letterCount: 6,
        explanation: 'Both UK and US spellings accepted.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaTypeDuelMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onTextChanged: (_) {},
            onSubmitWord: (w) => submitted = w,
          ),
        ),
      );

      // Skipping slot 0 (leaving gap at index 0) must never falsely concatenate/submit.
      await tester.tap(find.byKey(const Key('type_duel_slot_1')));
      await tester.pump();
      for (final ch in ['c', 'o', 'l', 'o', 'r']) {
        await tester.tap(find.byKey(Key('arena_key_$ch')));
        await tester.pump();
      }
      expect(submitted, isNull);

      // Clear back and type contiguous 5-letter 'color' inside 6-slot 'colour' -> auto-submits!
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('arena_key_backspace')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('type_duel_slot_0')));
      await tester.pump();
      for (final ch in ['c', 'o', 'l', 'o', 'r']) {
        await tester.tap(find.byKey(Key('arena_key_$ch')));
        await tester.pump();
      }
      expect(submitted, 'color');
    });

    testWidgets('ArenaRapidJudgeMechanic displays sentence and fires CORRECT/WRONG', (
      tester,
    ) async {
      int? lastIndex;
      bool? lastChoice;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.rapidJudge,
        id: 'RJ_T1',
        prompt: 'Judge grammar',
        correctAnswer: '',
        explanation: 'Grammar check.',
        rapidItems: [
          RapidJudgeItem(
            sentence: "She don't know.",
            isCorrect: false,
            rule: "Use doesn't.",
          ),
          RapidJudgeItem(
            sentence: 'They work hard.',
            isCorrect: true,
            rule: 'Correct.',
          ),
        ],
      );

      await tester.pumpWidget(
        _wrap(
          ArenaRapidJudgeMechanic(
            challenge: challenge,
            state: baseState.copyWith(rapidCurrentItemIndex: 0),
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onJudgeItem: (idx, ok) {
              lastIndex = idx;
              lastChoice = ok;
            },
          ),
        ),
      );

      expect(find.text("She don't know."), findsOneWidget);
      await tester.tap(find.text('Wrong'));
      await tester.pump();
      expect(lastIndex, 0);
      expect(lastChoice, isFalse);
    });

    testWidgets('ArenaSentenceBuildMechanic places word tiles & auto-submits', (
      tester,
    ) async {
      List<String>? submitted;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.sentenceBuild,
        id: 'SB_T1',
        prompt: 'Arrange the words',
        correctAnswer: 'Cats sleep well',
        shuffledWords: ['well', 'Cats', 'sleep'],
        wordCount: 3,
        explanation: 'Simple sentence.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaSentenceBuildMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onSubmitSentence: (w) => submitted = w,
          ),
        ),
      );

      // Placing wrong order first stays editable with Submit Answer button
      for (final word in ['well', 'Cats', 'sleep']) {
        await tester.tap(find.text(word).last);
        await tester.pump();
      }
      expect(submitted, isNull);
      expect(find.text('Submit Answer'), findsOneWidget);

      // Undo misplaced first tile ('well'), then re-tap from pool -> auto-submits right order
      await tester.tap(find.text('well').first);
      await tester.pump();
      await tester.tap(find.text('well').last);
      await tester.pump();
      expect(submitted, ['Cats', 'sleep', 'well']);
    });

    testWidgets('ArenaSpotErrorMechanic taps wrong word index', (
      tester,
    ) async {
      int? tappedIdx;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.spotError,
        id: 'SE_T1',
        prompt: 'Tap the WRONG word',
        correctAnswer: 'less',
        sentenceTokens: ['I', 'have', 'less', 'books'],
        errorTokenIndex: 2,
        errorToken: 'less',
        correctedToken: 'fewer',
        explanation: 'Use fewer for countable nouns.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaSpotErrorMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onTapToken: (idx) => tappedIdx = idx,
          ),
        ),
      );

      await tester.tap(find.text('less'));
      await tester.pump();
      expect(tappedIdx, 2);
    });

    testWidgets('ArenaMcqMechanic reuses hero & fires onSelectOption', (
      tester,
    ) async {
      int? chosen;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.mcq,
        id: 'MCQ_T1',
        prompt: 'Select synonym of "FAST":',
        correctAnswer: 'Quick',
        options: ['Slow', 'Quick', 'Calm', 'Weak'],
        correctIndex: 1,
        discipline: 'word_clash',
        explanation: 'Quick means fast.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaMcqMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onSelectOption: (idx) => chosen = idx,
          ),
        ),
      );

      expect(find.text('FAST'), findsOneWidget);
      await tester.tap(find.text('Quick'));
      await tester.pump();
      expect(chosen, 1);
    });

    testWidgets('ArenaSpeedSpellMechanic auto-advances OTP boxes & auto-submits', (
      tester,
    ) async {
      String? submitted;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.speedSpell,
        id: 'SP_T1',
        prompt: 'Meaning: to make clear',
        correctAnswer: 'clarify',
        displayMask: 'cl_r_fy',
        missingLetters: ['a', 'i'],
        missingPositions: [2, 4],
        explanation: 'Clarify.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaSpeedSpellMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onDraftChanged: (_) {},
            onSubmitLetters: (s) => submitted = s,
          ),
        ),
      );

      expect(find.byKey(const Key('speed_spell_blank_0')), findsOneWidget);
      expect(find.byKey(const Key('speed_spell_blank_1')), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      // Wrong letters allow review & deterministic backspace without instant lockout
      await tester.tap(find.byKey(const Key('arena_key_x')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_y')));
      await tester.pump();
      expect(submitted, isNull);
      expect(find.text('Submit Answer'), findsOneWidget);

      // Deterministic backspace clears blank 1 ('y'), then steps back to blank 0 ('x')
      await tester.tap(find.byKey(const Key('arena_key_backspace')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_backspace')));
      await tester.pump();

      // Type right missing letters 'a', 'i' -> auto-submits immediately!
      await tester.tap(find.byKey(const Key('arena_key_a')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_i')));
      await tester.pump();
      expect(submitted, 'ai');

      await tester.pumpWidget(
        _wrap(
          ArenaSpeedSpellMechanic(
            challenge: challenge,
            state: baseState.copyWith(isAnswered: true, isCorrect: true),
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onDraftChanged: (_) {},
            onSubmitLetters: (_) {},
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('arena_key_backspace')), findsNothing);
    });

    testWidgets('ArenaSpeedSpellMechanic lets player tap any blank tile directly to fix a typo', (
      tester,
    ) async {
      String? submitted;
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.speedSpell,
        id: 'SP_OVERTYPE',
        prompt: 'Meaning: to make clear',
        correctAnswer: 'clarify',
        displayMask: 'cl_r_fy',
        missingLetters: ['a', 'i'],
        missingPositions: [2, 4],
        explanation: 'Clarify.',
      );

      await tester.pumpWidget(
        _wrap(
          ArenaSpeedSpellMechanic(
            challenge: challenge,
            state: baseState,
            isDark: false,
            isMidnight: false,
            borderColor: AppColors.slate200,
            textPrimary: AppColors.slate900,
            textSecondary: AppColors.slate500,
            onDraftChanged: (_) {},
            onSubmitLetters: (s) => submitted = s,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('arena_key_a')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_u')));
      await tester.pump();
      expect(submitted, isNull);

      // Tap blank 1 directly and replace typo 'u' with 'i' -> auto-submits!
      await tester.tap(find.byKey(const Key('speed_spell_blank_1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('arena_key_i')));
      await tester.pump();
      expect(submitted, 'ai');
    });
  });

  group('Arena Support Widgets (RoundStrip, Rank, Rematch, History)', () {
    testWidgets('ArenaRoundStrip renders mechanic metadata', (
      tester,
    ) async {
      const challenge = ArenaChallenge(
        mechanic: ArenaMechanicType.typeDuel,
        id: 'TD_A1',
        prompt: 'Definition',
        correctAnswer: 'word',
        explanation: 'Exp',
      );

      await tester.pumpWidget(
        _wrap(
          const ArenaRoundStrip(
            challenge: challenge,
            currentRound: 2,
            totalRounds: 7,
            isDark: false,
          ),
        ),
      );

      expect(find.text('Round 2 of 7'), findsOneWidget);
      expect(find.text('Type Duel'), findsOneWidget);
      expect(find.text('Type the word from memory'), findsOneWidget);
    });

    testWidgets('ArenaRankBadge, ArenaRematchOverlay, ArenaMatchHistoryTile & ArenaResultDialog breakdown render cleanly', (
      tester,
    ) async {
      final record = ArenaMatchRecord(
        id: 'M1',
        roomCode: 'VOWL-DUEL-999999',
        opponentName: 'LexiconKing',
        opponentRank: ArenaRank.champion,
        result: 'win',
        myScore: 520,
        rivalScore: 410,
        myCorrectCount: 6,
        rivalCorrectCount: 5,
        rounds: const [
          ArenaRoundResult(
            mechanic: ArenaMechanicType.wordSnap,
            isCorrect: true,
            myTimeMs: 4000,
            myPoints: 73,
          ),
        ],
        timestamp: DateTime.now(),
      );

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              children: [
                ArenaRankBadge.fromWins(duelWins: 35, compact: false),
                ArenaMatchHistoryTile(record: record, isDark: false),
                ArenaRematchOverlay(
                  requesterName: 'LexiconKing',
                  onAccept: () {},
                  onDecline: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.textContaining('CHAMPION'), findsOneWidget);
      expect(find.text('LexiconKing'), findsOneWidget);
      expect(find.text('520 vs 410'), findsOneWidget);
      expect(find.text('LexiconKing wants a rematch'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          ArenaResultDialog(
            isWinner: true,
            myScore: 520,
            rivalScore: 410,
            myCorrectCount: 7,
            rivalCorrectCount: 5,
            myTotalTimeMs: 32000,
            rivalTotalTimeMs: 41000,
            rivalName: 'LexiconKing',
            payoutCoins: 60,
            totalRounds: 7,
            myDuelWins: 18,
            rivalDuelWins: 35,
            showConfetti: false,
            roundResults: const [
              ArenaRoundResult(
                mechanic: ArenaMechanicType.wordSnap,
                isCorrect: false,
                myTimeMs: 4000,
                myPoints: 0,
                prompt: 'Unscramble: very large',
                correctAnswer: 'enormous',
                explanation: 'Enormous means very large.',
              ),
              ArenaRoundResult(
                mechanic: ArenaMechanicType.rapidJudge,
                isCorrect: true,
                myTimeMs: 12000,
                myPoints: 50,
                rapidCorrectItems: 5,
                rapidTotalItems: 6,
              ),
            ],
            onRematch: () {},
            onClose: () {},
          ),
        ),
      );

      expect(find.text('Round breakdown'), findsOneWidget);
      expect(find.textContaining('7/7'), findsAtLeastNWidgets(1));
      expect(find.text('Victory'), findsOneWidget);
      expect(find.text('You won +60 coins.'), findsNothing);
      expect(find.byIcon(LucideIcons.trophy), findsNWidgets(2));
      expect(find.byIcon(LucideIcons.shieldAlert), findsNothing);
      expect(find.byIcon(LucideIcons.crown), findsNothing);

      // Tapping a round breakdown chip expands the mistake/explanation review card
      final chipFinder = find.textContaining('Word Snap');
      await tester.ensureVisible(chipFinder);
      await tester.pump();
      await tester.tap(chipFinder);
      await tester.pump();
      expect(find.text('Answer: enormous'), findsOneWidget);
      expect(find.text('Enormous means very large.'), findsOneWidget);
    });

    testWidgets('ArenaResultDialog Defeat card places outcome badge in center and coins once in rewards', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          ArenaResultDialog(
            isWinner: false,
            myScore: 310,
            rivalScore: 480,
            myCorrectCount: 4,
            rivalCorrectCount: 6,
            myTotalTimeMs: 28000,
            rivalTotalTimeMs: 24000,
            myName: 'Muhammad Khan',
            rivalName: 'Sophia Chen',
            payoutCoins: 10,
            totalRounds: 7,
            showConfetti: false,
            onRematch: () {},
            onClose: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Defeat'), findsOneWidget);
      expect(find.text('+10 coins returned.'), findsNothing);
      expect(find.text('Coins Returned'), findsOneWidget);
      expect(find.text('+10 coins'), findsOneWidget);
      expect(find.byIcon(LucideIcons.trophy), findsOneWidget);
      expect(find.byIcon(LucideIcons.shieldAlert), findsNothing);
      expect(find.byIcon(LucideIcons.crown), findsNothing);
    });

    testWidgets('ArenaResultDialog keeps avatars, scores, and badges aligned even when one name wraps to 2 lines', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          ArenaResultDialog(
            isWinner: false,
            myScore: 310,
            rivalScore: 480,
            myCorrectCount: 4,
            rivalCorrectCount: 6,
            myTotalTimeMs: 28000,
            rivalTotalTimeMs: 24000,
            myName: 'Alexander Hamilton Senior Junior III',
            rivalName: 'Bot',
            payoutCoins: 10,
            totalRounds: 7,
            showConfetti: false,
            onRematch: () {},
            onClose: () {},
          ),
        ),
      );
      await tester.pump();

      final myAvatarCenter = tester.getCenter(find.byType(CircleAvatar).first);
      final trophyCenter = tester.getCenter(find.byIcon(LucideIcons.trophy));
      expect(myAvatarCenter.dy, closeTo(trophyCenter.dy, 1.0));

      final myScoreCenter = tester.getCenter(find.text('310'));
      final rivalScoreCenter = tester.getCenter(find.text('480'));
      expect(myScoreCenter.dy, closeTo(rivalScoreCenter.dy, 1.0));

      final longNameParagraph = tester.widget<Text>(
        find.text('Alexander Hamilton Senior Junior III'),
      );
      expect(longNameParagraph.maxLines, 2);
    });

    testWidgets('ArenaResultDialog shows post-match rewarded ad boost for free users and hides ads for VIP', (
      tester,
    ) async {
      var watchCalls = 0;
      await tester.pumpWidget(
        _wrap(
          ArenaResultDialog(
            isWinner: true,
            myScore: 510,
            rivalScore: 400,
            myCorrectCount: 6,
            rivalCorrectCount: 5,
            myName: 'Aria',
            rivalName: 'Bot',
            payoutCoins: 50,
            totalRounds: 7,
            showConfetti: false,
            isPremium: false,
            onWatchBonusAd: () async {
              watchCalls++;
              return 50;
            },
            onRematch: () {},
            onClose: () {},
          ),
        ),
      );
      await tester.pump();

      final adCta = find.text('Double Coins');
      expect(adCta, findsOneWidget);
      expect(find.text('+50 coins'), findsNWidgets(2));
      await tester.ensureVisible(adCta);
      await tester.tap(adCta);
      await tester.pumpAndSettle();

      expect(watchCalls, 1);
      expect(find.text('Bonus Claimed (+50 coins)'), findsOneWidget);

      // Second tap must be ignored once claimed.
      await tester.tap(find.text('Bonus Claimed (+50 coins)'));
      await tester.pump();
      expect(watchCalls, 1);

      // VIP users never see rewarded ad buttons.
      await tester.pumpWidget(
        _wrap(
          ArenaResultDialog(
            isWinner: false,
            myScore: 300,
            rivalScore: 450,
            myName: 'VIP User',
            rivalName: 'Bot',
            payoutCoins: 10,
            totalRounds: 7,
            showConfetti: false,
            isPremium: true,
            onWatchBonusAd: () async => 20,
            onRematch: () {},
            onClose: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Double Coins'), findsNothing);
      expect(find.text('Get 20 Coins Back'), findsNothing);
      expect(find.text('Watch short video'), findsNothing);
    });
  });
}
