import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/reading/presentation/bloc/reading_bloc.dart';
import 'package:vowl/features/reading/presentation/widgets/reading_content_area.dart';
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/presentation/widgets/games/headers/vowl_universal_game_header.dart';
import 'package:vowl/core/presentation/widgets/games/dialogs/vowl_pause_bottom_sheet.dart';
import 'package:vowl/features/reading/presentation/widgets/reading_passage_area.dart';

import 'package:vowl/core/presentation/layout/game_base_layout.dart';
import 'package:vowl/core/presentation/models/game_scaffold_config.dart';

/// Base scaffolding layout providing standard header, peeking mascot, and footer for reading games.
class ReadingBaseLayout extends StatelessWidget {
  /// The active reading game subtype.
  final GameSubtype gameType;

  /// The difficulty or curriculum level of the current game.
  final int level;

  /// Main interactive game content widget.
  final Widget child;

  /// Whether an answer has been evaluated.
  final bool isAnswered;

  /// Whether the evaluated answer was correct, or null if unanswered.
  final bool? isCorrect;

  /// Callback invoked when proceeding past an evaluated question.
  final VoidCallback onContinue;

  /// Callback invoked when requesting a hint.
  final VoidCallback onHint;

  /// Whether confetti celebration particles should be rendered.
  final bool showConfetti;

  /// Whether the quest has ended in final failure.
  final bool isFinalFailure;

  /// Optional reading passage displayed in the upper reading section.
  final String? passage;

  /// Whether the main content area should wrap its children in a scroll view.
  final bool useScrolling;

  /// Whether default content horizontal and vertical padding should be omitted.
  final bool disablePadding;

  /// Whether this reading game features a secondary interaction stage.
  final bool hasStage2;

  /// Optional callback invoked when pausing the game.
  final VoidCallback? onPause;

  /// Optional callback invoked when resuming the game.
  final VoidCallback? onResume;

  /// Creates a [ReadingBaseLayout] widget.
  const ReadingBaseLayout({
    super.key,
    required this.gameType,
    required this.level,
    required this.child,
    required this.isAnswered,
    this.isCorrect,
    this.isFinalFailure = false,
    required this.onContinue,
    required this.onHint,
    this.showConfetti = false,
    this.passage,
    this.useScrolling = false,
    this.disablePadding = false,
    this.hasStage2 = false,
    this.onPause,
    this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buddyInfo = context.select<AuthBloc, ({String id, String? nickname})>(
      (bloc) => (
        id: bloc.state.user?.vowlMascot ?? 'vowl_prime',
        nickname: bloc.state.user?.getBuddyNickname(),
      ),
    );
    final mascotId = buddyInfo.id;
    final mascotName = VowlAssets.resolveBuddyDisplayName(
      mascotId,
      customNickname: buddyInfo.nickname,
      context: context,
    );

    return BlocBuilder<ReadingBloc, ReadingState>(
      // We wrap GameBaseLayout with BlocBuilder just to get the current state
      // for the child wrapper (ReadingContentArea needs to know if it's over/complete).
      // Wait, GameScaffoldConfig is rebuilt on state changes anyway because GameBaseLayout builds internally.
      // But we can just use the state from the BlocProvider directly without the builder if we extract the config inside.
      builder: (context, state) {
        final isComplete = state is ReadingGameComplete;
        final isGameOver = state is ReadingGameOver;
        final lives = state.livesRemaining;

        final wrappedChild = ReadingContentArea(
          isAnswered: isAnswered,
          useScrolling: useScrolling,
          disablePadding: disablePadding,
          lives: lives,
          isCorrect: isCorrect,
          isGameComplete: isComplete,
          isGameOver: isGameOver,
          mascotId: mascotId,
          mascotName: mascotName,
          child: child,
        );

        final config = GameScaffoldConfig(
          gameType: gameType,
          level: level,
          child: wrappedChild, // Use the wrapped child!
          isAnswered: isAnswered,
          isCorrect: isCorrect,
          isFinalFailure: isFinalFailure,
          onContinue: onContinue,
          onHint: onHint,
          showConfetti: showConfetti,
          useScrolling: false, // ReadingContentArea handles scrolling
          disablePadding: true, // ReadingContentArea handles padding
          onBriefingShow: onPause,
          onBriefingDismiss: onResume,
        );

        return GameBaseLayout<ReadingBloc, ReadingState>(
          config: config,
          stateMapper: (s) => s,
          onRetry: () => context.read<ReadingBloc>().add(
            FetchReadingQuests(gameType: gameType, level: level),
          ),
          onRestoreLife: () =>
              context.read<ReadingBloc>().add(const RestoreLife()),
          headerBuilder: (context, s, progress, lvs) {
            final theme = LevelThemeHelper.of(
              context,
              gameType.name,
              level: level,
            );

            final currentQuest = s is ReadingLoaded ? s.currentQuest : null;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VowlUniversalGameHeader(
                  level: level,
                  category: 'reading',
                  progress: progress,
                  lives: lvs,
                  hintText: currentQuest?.hint,
                  isHintUsedOnCurrentQuest: (s is ReadingLoaded) ? s.hintUsed : false,
                  isHintEnabled: currentQuest != null && !isAnswered,
                  onPause: () {
                    onPause?.call();
                    VowlPauseBottomSheet.show(
                      context,
                      category: 'reading',
                      onResume: onResume,
                      onRestart: () {
                        context.read<ReadingBloc>().add(
                          FetchReadingQuests(gameType: gameType, level: level),
                        );
                      },
                    );
                  },
                  onHint: () {
                    context.read<ReadingBloc>().add(const ReadingHintUsed());
                    onHint();
                  },
                ),
                if (passage != null && !isAnswered)
                  ReadingPassageArea(
                    passage: passage!,
                    primaryColor: theme.primaryColor,
                    isDark: isDark,
                  ),
              ],
            );
          },
          feedbackBuilder: (context, s) {
            if (s is! ReadingLoaded) return const SizedBox.shrink();
            final theme = LevelThemeHelper.of(
              context,
              gameType.name,
              level: level,
            );
            final quest = s.currentQuest;
            String? explanation = quest.explanation;
            final resolvedIsFinalFailure = s.isFinalFailure;
            if (explanation == null &&
                isCorrect == false &&
                resolvedIsFinalFailure) {
              if (quest.correctAnswerIndex != null &&
                  quest.options != null &&
                  quest.options!.isNotEmpty) {
                explanation = quest.options![quest.correctAnswerIndex!];
              }
            }

            final ruleContent = quest.passage ?? explanation;
            final finalExplanation = (ruleContent == explanation)
                ? null
                : explanation;

            return GameFeedbackCard(
              isCorrect: isCorrect,
              isFinalFailure: resolvedIsFinalFailure,
              livesRemaining: s.livesRemaining,
              onContinue: onContinue,
              isDark: isDark,
              primaryColor: theme.primaryColor,
              explanation: finalExplanation,
              ruleTitle: context.tr(
                'common.reading_context',
                fallback: 'READING CONTEXT',
              ),
              ruleContent: ruleContent,
              isTwoStageGame: hasStage2,
            );
          },
        );
      },
    );
  }
}
