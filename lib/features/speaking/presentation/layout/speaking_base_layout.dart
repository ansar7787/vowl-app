import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/speaking/presentation/bloc/speaking_bloc.dart';
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
import 'package:vowl/core/presentation/widgets/games/headers/vowl_universal_game_header.dart';
import 'package:vowl/core/presentation/widgets/games/dialogs/vowl_pause_bottom_sheet.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/speaking/presentation/widgets/speaking_peeking_mascot.dart';

import 'package:vowl/core/presentation/layout/game_base_layout.dart';
import 'package:vowl/core/presentation/models/game_scaffold_config.dart';

// =============================================================================
// SpeakingBaseLayout
// =============================================================================

/// Common screen layout scaffold providing standard headers, feedback, and dialogs for speaking challenges.
class SpeakingBaseLayout extends StatelessWidget {
  /// Speaking subgame variant.
  final GameSubtype gameType;

  /// Target progression difficulty level.
  final int level;

  /// Main question or interaction body widget.
  final Widget child;

  /// Whether the user has submitted their verbal attempt.
  final bool isAnswered;

  /// Whether the submitted attempt was evaluated as correct.
  final bool? isCorrect;

  /// Whether all retry lives have been exhausted.
  final bool isFinalFailure;

  /// Callback executed when tapping continue to advance.
  final VoidCallback onContinue;

  /// Callback executed when tapping the hint button.
  final VoidCallback onHint;

  /// Whether victory confetti should be displayed.
  final bool showConfetti;

  /// Whether internal body content should enable scrolling.
  final bool useScrolling;

  /// Whether horizontal outer padding should be omitted.
  final bool disablePadding;

  /// Whether the hint action button is rendered in the header.
  final bool showHintButton;

  /// Optional service overrides — inject mocks in widget tests to avoid
  /// requiring a live DI container. Production code leaves these null and
  /// the State falls back to [di.sl].

  /// Optional text-to-speech engine override.
  final TtsService? ttsService;

  /// Optional sound effects service override.
  final SoundService? soundService;

  /// Optional haptic feedback service override.
  final HapticService? hapticService;

  /// Optional callback invoked when pausing the game.
  final VoidCallback? onPause;

  /// Optional callback invoked when resuming the game.
  final VoidCallback? onResume;

  /// Creates a [SpeakingBaseLayout] scaffold.
  const SpeakingBaseLayout({
    super.key,
    required this.gameType,
    required this.level,
    required this.child,
    required this.isAnswered,
    required this.onContinue,
    required this.onHint,
    this.showHintButton = true,

    this.isCorrect,
    this.isFinalFailure = false,
    this.showConfetti = false,
    this.useScrolling = false,
    this.disablePadding = false,
    this.ttsService,
    this.soundService,
    this.hapticService,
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
      onBriefingShow: onPause,
      onBriefingDismiss: onResume,
    );

    return GameBaseLayout<SpeakingBloc, SpeakingState>(
      config: config,
      stateMapper: (s) => s,
      onRetry: () => context.read<SpeakingBloc>().add(
        FetchSpeakingQuests(gameType: gameType, level: level),
      ),
      onRestoreLife: () =>
          context.read<SpeakingBloc>().add(const RestoreLife()),

      headerBuilder: (context, state, progress, lives) {
        final isLoaded = state is SpeakingLoaded;
        final currentQuest = isLoaded ? state.currentQuestOrNull : null;
        final isHintUsed = isLoaded ? state.hintUsed : false;

        return VowlUniversalGameHeader(
          level: level,
          category: 'speaking',
          progress: progress,
          lives: lives,
          hintText: currentQuest?.hint,
          isHintUsedOnCurrentQuest: isHintUsed,
          isHintEnabled: showHintButton && currentQuest != null && !isAnswered,
          onPause: () {
            onPause?.call();
            VowlPauseBottomSheet.show(
              context,
              category: 'speaking',
              onResume: onResume,
              onRestart: () {
                context.read<SpeakingBloc>().add(
                  FetchSpeakingQuests(gameType: gameType, level: level),
                );
              },
            );
          },
          onHint: () {
            context.read<SpeakingBloc>().add(const SpeakingHintUsed());
            onHint();
          },
        );
      },
      mascotBuilder: (context, state, lives) {
        return SpeakingPeekingMascot(
          state: state,
          lives: lives,
          isCorrect: isCorrect,
          isAnswered: isAnswered,
          mascotId: mascotId,
          mascotName: mascotName,
        );
      },
      feedbackBuilder: (context, state) {
        if (state is! SpeakingLoaded) return const SizedBox.shrink();
        final theme = LevelThemeHelper.of(context, 'speaking', level: level);

        final quest = state.currentQuest;
        String? explanation = quest.explanation;
        final resolvedIsFinalFailure = state.isFinalFailure;
        if (explanation == null &&
            isCorrect == false &&
            resolvedIsFinalFailure) {
          if (quest.correctAnswerIndex != null &&
              quest.options != null &&
              quest.options!.isNotEmpty) {
            explanation = quest.options![quest.correctAnswerIndex!];
          }
        }

        final ruleContent = quest.meaning ?? explanation;
        final finalExplanation = (ruleContent == explanation)
            ? null
            : explanation;

        final finalSampleAnswer =
            (quest.sampleAnswer != null &&
                quest.sampleAnswer!.startsWith('Here is a sample response'))
            ? quest.correctAnswer
            : quest.sampleAnswer;

        return GameFeedbackCard(
          isCorrect: isCorrect,
          isFinalFailure: resolvedIsFinalFailure,
          livesRemaining: state.livesRemaining,
          onContinue: onContinue,
          isDark: isDark,
          primaryColor: theme.primaryColor,
          explanation: finalExplanation,
          ruleTitle: context.tr(
            'common.speaking_tip',
            fallback: 'SPEAKING TIP',
          ),
          ruleContent: ruleContent,
          sampleAnswer: finalSampleAnswer,
        );
      },
    );
  }
}
