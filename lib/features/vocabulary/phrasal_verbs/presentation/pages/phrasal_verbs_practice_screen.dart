import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/controllers/phrasal_verbs_practice_controller.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_action_domino_view.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_daily_pair_view.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_phase_chrome.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_split_or_stick_view.dart';

/// Practice phase for Phrasal Verbs: Action Domino, Split-or-Stick, and Daily Pair.
class PhrasalVerbsPracticeScreen extends StatefulWidget {
  final int level;
  final Future<List<PhrasalPracticeExercise>> Function(int level)? loader;
  final VoidCallback? onCompleted;

  const PhrasalVerbsPracticeScreen({
    super.key,
    required this.level,
    this.loader,
    this.onCompleted,
  });

  @override
  State<PhrasalVerbsPracticeScreen> createState() =>
      _PhrasalVerbsPracticeScreenState();
}

class _PhrasalVerbsPracticeScreenState
    extends State<PhrasalVerbsPracticeScreen> {
  late final PhrasalVerbsPracticeController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = PhrasalVerbsPracticeController(customLoader: widget.loader);
    _controller.load(widget.level);
    if (di.sl.isRegistered<TtsService>()) {
      try {
        unawaited(di.sl<TtsService>().preWarm(locale: 'en-US'));
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleComplete() {
    if (!_controller.nextExercise()) {
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'phrasalVerbs',
        level: widget.level,
        phase: 'practice',
        onOverrideComplete: widget.onCompleted,
      );
    } else {
      VocabularyScrollbar.resetOffset(context, _scrollController);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = LevelThemeHelper.getTheme(
      'vocabulary',
      level: widget.level,
    ).primaryColor;

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, isLoading, _) {
        return ValueListenableBuilder<String?>(
          valueListenable: _controller.errorMessage,
          builder: (context, errorMessage, _) {
            return ValueListenableBuilder<List<PhrasalPracticeExercise>>(
              valueListenable: _controller.exercises,
              builder: (context, exercises, _) {
                return ValueListenableBuilder<int>(
                  valueListenable: _controller.currentIndex,
                  builder: (context, currentIndex, _) {
                    return ValueListenableBuilder<bool>(
                      valueListenable: _controller.isSolved,
                      builder: (context, isSolved, _) {
                        final hasData =
                            !isLoading &&
                            errorMessage == null &&
                            exercises.isNotEmpty;
                        final isLast =
                            hasData && currentIndex >= exercises.length - 1;
                        final actionLabel = isSolved
                            ? (isLast ? 'Enter Mastery' : 'Next Exercise')
                            : 'Complete Above';

                        return PracticePhaseScaffold(
                          title: 'Phrasal Gym',
                          gameType: 'phrasalVerbs',
                          level: widget.level,
                          currentExerciseIndex: hasData ? currentIndex : 0,
                          totalExercises: hasData ? exercises.length : 1,
                          isLoading: isLoading,
                          isHintAvailable: hasData,
                          onHint: hasData ? _controller.toggleHint : null,
                          actionLabel: actionLabel,
                          isActionEnabled: hasData && isSolved,
                          onComplete: _handleComplete,
                          child: _buildBody(
                            isLoading: isLoading,
                            errorMessage: errorMessage,
                            exercises: exercises,
                            currentIndex: currentIndex,
                            isSolved: isSolved,
                            primaryColor: primaryColor,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBody({
    required bool isLoading,
    required String? errorMessage,
    required List<PhrasalPracticeExercise> exercises,
    required int currentIndex,
    required bool isSolved,
    required Color primaryColor,
  }) {
    if (isLoading) {
      return VocabularyPhaseShimmer(primaryColor: primaryColor);
    }

    if (errorMessage != null || exercises.isEmpty) {
      return GameErrorView(
        message: errorMessage ?? 'Unable to load practice exercises.',
        primaryColor: primaryColor,
        onRetry: () => _controller.load(widget.level),
      );
    }

    final ex = exercises[currentIndex.clamp(0, exercises.length - 1)];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String modeBadge = switch (ex) {
      ActionDominoExercise _ => 'Meaning in context',
      SplitOrStickExercise _ => 'Word order',
      DailyPairExercise _ => 'Daily pair',
    };

    return VocabularyScrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
        child: ValueListenableBuilder<int>(
        valueListenable: _controller.shakeCount,
        builder: (context, shakeCount, _) {
          return ShakeableWrapper(
            shakeCount: shakeCount,
            offset: 4,
            duration: const Duration(milliseconds: 240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PracticeModeHeader(
                  modeBadge: modeBadge,
                  currentIndex: currentIndex,
                  totalCount: exercises.length,
                  isSolved: isSolved,
                  primaryColor: primaryColor,
                ),
                // Hint Banner (toggled via PracticePhaseScaffold AppBar bulb)
                ValueListenableBuilder<bool>(
                  valueListenable: _controller.hintVisible,
                  builder: (context, showHint, _) {
                    if (!showHint || ex.hint.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      margin: EdgeInsets.only(bottom: 12.h),
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: AppColors.amber500.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppColors.amber500.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        ex.hint,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                    );
                  },
                ),

                // Active Mini-Game View
                switch (ex) {
                  ActionDominoExercise domino =>
                    ValueListenableBuilder<String?>(
                      valueListenable: _controller.selectedDominoParticle,
                      builder: (context, selectedParticle, _) {
                        return PracticeActionDominoView(
                          exercise: domino,
                          selectedParticle: selectedParticle,
                          isSolved: isSolved,
                          primaryColor: primaryColor,
                          onSelectCandidate: _controller.selectDominoCandidate,
                          onSpeak: _controller.speak,
                        );
                      },
                    ),
                  SplitOrStickExercise split =>
                    ValueListenableBuilder<Set<String>>(
                      valueListenable: _controller.foundSplitTracks,
                      builder: (context, foundTracks, _) {
                        return ValueListenableBuilder<String?>(
                          valueListenable: _controller.lastRejectedTrack,
                          builder: (context, rejected, _) {
                            return PracticeSplitOrStickView(
                              exercise: split,
                              foundTracks: foundTracks,
                              lastRejectedTrack: rejected,
                              isSolved: isSolved,
                              primaryColor: primaryColor,
                              onTryTrack: _controller.trySplitTrack,
                            );
                          },
                        );
                      },
                    ),
                  DailyPairExercise pair => ValueListenableBuilder<String?>(
                    valueListenable: _controller.step1Choice,
                    builder: (context, s1, _) {
                      return ValueListenableBuilder<String?>(
                        valueListenable: _controller.step2Choice,
                        builder: (context, s2, _) {
                          return PracticeDailyPairView(
                            exercise: pair,
                            step1Choice: s1,
                            step2Choice: s2,
                            primaryColor: primaryColor,
                            onSelectStep: _controller.selectPairStep,
                          );
                        },
                      );
                    },
                  ),
                },

                // Coaching Feedback Strip
                ValueListenableBuilder<String?>(
                  valueListenable: _controller.feedbackMessage,
                  builder: (context, feedback, _) {
                    if (feedback == null || feedback.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    final ok = _controller.feedbackIsSuccess.value ?? false;
                    final phrase = _speakableFor(ex);
                    return PracticeCoachingBanner(
                      feedback: feedback,
                      isSuccess: ok,
                      isSolved: isSolved,
                      speakablePhrase: phrase,
                      onListen: () => _controller.speak(phrase),
                    );
                  },
                ),
                SizedBox(height: 16.h),
              ],
            ),
          );
        },
      ),
      ),
    );
  }

  String _speakableFor(PhrasalPracticeExercise ex) => switch (ex) {
    ActionDominoExercise d => d.textToSpeak.isNotEmpty ? d.textToSpeak : d.word,
    SplitOrStickExercise s =>
      s.validTracks.contains('split')
          ? '${s.sentencePrefix} ${s.verb} ${s.pill} ${s.particle} ${s.sentenceSuffix}'
                .trim()
          : '${s.sentencePrefix} ${s.verb} ${s.particle} ${s.pill} ${s.sentenceSuffix}'
                .trim(),
    DailyPairExercise p =>
      '${p.step1Verb} ${p.step1Target}. ${p.step2Verb} ${p.step2Target}.',
  };
}
