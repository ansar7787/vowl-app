import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/writing/presentation/bloc/writing_bloc.dart';
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
import 'package:vowl/features/writing/presentation/bloc/writing_event.dart';
import 'package:vowl/features/writing/presentation/bloc/writing_state.dart';
import 'package:vowl/core/presentation/layout/game_base_layout.dart';
import 'package:vowl/core/presentation/widgets/games/headers/vowl_universal_game_header.dart';
import 'package:vowl/core/presentation/widgets/games/dialogs/vowl_pause_bottom_sheet.dart';
import 'package:vowl/features/writing/presentation/widgets/writing_peeking_mascot.dart';
import 'package:vowl/core/presentation/models/game_scaffold_config.dart';
import 'package:vowl/core/theme/app_spacing.dart';

/// Base layout container for writing games, providing standard headers, feedback cards, and mascot overlays.
class WritingBaseLayout extends StatelessWidget {
  /// The active writing game subtype.
  final GameSubtype gameType;

  /// Progression level index.
  final int level;

  /// Primary interaction child widget.
  final Widget child;

  /// Whether the current question has been answered.
  final bool isAnswered;

  /// Verification status (`true` if correct, `false` if wrong, `null` if pending).
  final bool? isCorrect;

  /// Callback invoked when the user advances to the next question.
  final VoidCallback onContinue;

  /// Callback invoked when a hint is requested.
  final VoidCallback onHint;

  /// Whether celebration confetti should be triggered.
  final bool showConfetti;

  /// Whether the user failed the question after all allowed retries.
  final bool isFinalFailure;

  /// Whether the scaffold content should be scrollable.
  final bool useScrolling;

  /// Whether standard edge insets should be omitted.
  final bool disablePadding;

  /// Optional callback invoked when pausing the game.
  final VoidCallback? onPause;

  /// Optional callback invoked when resuming the game.
  final VoidCallback? onResume;

  /// Creates a [WritingBaseLayout] instance.
  const WritingBaseLayout({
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
    this.useScrolling = false,
    this.disablePadding = false,
    this.onPause,
    this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    final config = GameScaffoldConfig(
      gameType: gameType,
      level: level,
      child: child,
      isAnswered: isAnswered,
      isCorrect: isCorrect,
      isFinalFailure: isFinalFailure,
      onContinue: onContinue,
      onHint: onHint,
      showConfetti: showConfetti,
      useScrolling: useScrolling,
      disablePadding: disablePadding,
      resizeToAvoidBottomInset: false,
      horizontalPadding: AppSpacing.compact,
      onBriefingShow: onPause,
      onBriefingDismiss: onResume,
    );

    return GameBaseLayout<WritingBloc, WritingState>(
      config: config,
      stateMapper: (s) => s,
      onRetry: () => context.read<WritingBloc>().add(
        FetchWritingQuests(gameType: gameType, level: level),
      ),
      onRestoreLife: () => context.read<WritingBloc>().add(const RestoreLife()),

      headerBuilder: (context, state, progress, lives) {
        final isLoaded = state is WritingLoaded;
        final currentQuest = isLoaded ? state.currentQuestOrNull : null;
        final hintShouldBeEnabled = currentQuest != null && !isAnswered;
        final isHintUsed = isLoaded ? state.hintUsed : false;

        return VowlUniversalGameHeader(
          level: level,
          category: 'writing',
          progress: progress,
          lives: lives,
          hintText: currentQuest?.hint,
          isHintUsedOnCurrentQuest: isHintUsed,
          isHintEnabled: hintShouldBeEnabled,
          onPause: () {
            onPause?.call();
            VowlPauseBottomSheet.show(
              context,
              category: 'writing',
              onResume: onResume,
              onRestart: () {
                context.read<WritingBloc>().add(
                  FetchWritingQuests(gameType: gameType, level: level),
                );
              },
            );
          },
          onHint: () {
            context.read<WritingBloc>().add(const WritingHintUsed());
            onHint();
          },
        );
      },
      mascotBuilder: (context, state, lives) {
        final theme = LevelThemeHelper.of(context, 'writing', level: level);
        return WritingPeekingMascot(
          state: state,
          lives: lives,
          isCorrect: isCorrect,
          isAnswered: isAnswered,
          theme: theme,
        );
      },
      feedbackBuilder: (context, state) {
        if (state is! WritingLoaded) return const SizedBox.shrink();
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final theme = LevelThemeHelper.of(context, 'writing', level: level);
        final quest = state.currentQuest;
        final explanation = quest.explanation;
        final ruleContent = quest.context ?? quest.situation ?? explanation;
        final finalExplanation = (ruleContent == explanation)
            ? null
            : explanation;
        final resolvedIsFinalFailure = state.isFinalFailure;

        return GameFeedbackCard(
          isCorrect: isCorrect,
          isFinalFailure: resolvedIsFinalFailure,
          livesRemaining: state.livesRemaining,
          onContinue: onContinue,
          isDark: isDark,
          primaryColor: theme.primaryColor,
          explanation: finalExplanation,
          ruleTitle: 'WRITING CONTEXT',
          ruleContent: ruleContent,
          sampleAnswer: quest.sampleAnswer ?? quest.correctAnswer,
          requiredPoints: quest.requiredPoints,
        );
      },
    );
  }
}
