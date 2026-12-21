import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_tts_helper.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/antonym_translatable_area.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/practice_counter_dialogue_view.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/practice_story_reverser_view.dart';

/// Guided Practice phase screen for Antonym Search:
/// Story Sentiment Reverser & Counter-Dialogue Builder.
class AntonymSearchPracticeScreen extends StatefulWidget {
  final int level;

  const AntonymSearchPracticeScreen({super.key, required this.level});

  @override
  State<AntonymSearchPracticeScreen> createState() =>
      _AntonymSearchPracticeScreenState();
}

class _AntonymSearchPracticeScreenState
    extends State<AntonymSearchPracticeScreen> {
  late final AntonymPracticeController _controller;
  final ScrollController _scrollController = ScrollController();
  bool _didStartLoad = false;

  @override
  void initState() {
    super.initState();
    _controller = AntonymPracticeController();
    unawaited(AntonymTtsHelper.preWarmConfiguredLanguages());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartLoad) {
      _didStartLoad = true;
      _controller.loadLevel(
        widget.level,
        bundle: DefaultAssetBundle.of(context),
      );
    }
  }

  @override
  void dispose() {
    AntonymTtsHelper.stopAll();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onPrimaryAction() {
    final ex = _controller.currentExercise;
    if (ex == null) {
      _finishPracticePhase();
      return;
    }

    if (!_controller.isExerciseComplete.value) {
      if (!ex.isStoryReverser) {
        _controller.checkDialogueAnswer();
      }
      return;
    }

    final moved = _controller.advanceExercise();
    if (moved) {
      VocabularyScrollbar.resetOffset(context, _scrollController);
    } else {
      _finishPracticePhase();
    }
  }

  void _finishPracticePhase() {
    AntonymTtsHelper.stopAll();
    VocabularyPhaseNavigator.completePhase(
      context,
      gameType: 'antonymSearch',
      level: widget.level,
      phase: 'practice',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, loading, _) {
        if (loading) {
          return PracticePhaseScaffold(
            title: context.tr(
              'antonym_search_ui.practice_title',
              fallback: 'Practice',
            ),
            gameType: 'antonymSearch',
            level: widget.level,
            currentExerciseIndex: 0,
            totalExercises: 1,
            isLoading: true,
            isActionEnabled: false,
            onComplete: () {},
            child: const VocabularyPhaseShimmer(primaryColor: CategoryColors.vocabulary),
          );
        }

        return ListenableBuilder(
          listenable: Listenable.merge([
            _controller.exercises,
            _controller.currentIndex,
            _controller.isExerciseComplete,
            _controller.solvedSlots,
            _controller.placedWords,
            _controller.showHint,
          ]),
          builder: (context, _) {
            final list = _controller.exercises.value;
            final index = _controller.currentIndex.value;
            final ex = _controller.currentExercise;
            final isComplete = _controller.isExerciseComplete.value;
            final isLast = list.isEmpty || index >= list.length - 1;

            final String actionLabel;
            final bool actionEnabled;
            if (ex == null) {
              actionLabel = context.tr(
                'antonym_search_ui.practice_cta_enter_mastery',
                fallback: 'Start Challenge',
              );
              actionEnabled = true;
            } else if (isComplete) {
              actionLabel = isLast
                  ? context.tr(
                      'antonym_search_ui.practice_cta_enter_mastery',
                      fallback: 'Start Challenge',
                    )
                  : context.tr(
                      'antonym_search_ui.practice_cta_next_exercise',
                      fallback: 'Next',
                    );
              actionEnabled = true;
            } else if (ex.isStoryReverser) {
              final remaining =
                  ex.correctAnswers.length -
                  _controller.solvedSlots.value.length;
              actionLabel = remaining == 1
                  ? context.tr(
                      'antonym_search_ui.practice_cta_flip_remaining_one',
                      fallback: 'Replace 1 highlighted word',
                    )
                  : context.tr(
                      'antonym_search_ui.practice_cta_flip_remaining_many',
                      args: ['$remaining'],
                      fallback: 'Replace $remaining highlighted words',
                    );
              actionEnabled = false;
            } else {
              actionLabel = context.tr(
                'antonym_search_ui.practice_cta_check_reply',
                fallback: 'Check Answer',
              );
              actionEnabled = _controller.canCheckDialogue;
            }

            return PracticePhaseScaffold(
              title: context.tr(
                'antonym_search_ui.practice_title',
                fallback: 'Practice',
              ),
              gameType: 'antonymSearch',
              level: widget.level,
              currentExerciseIndex: index,
              totalExercises: list.isEmpty ? 1 : list.length,
              onHint: ex != null && ex.hint.isNotEmpty
                  ? _controller.toggleHint
                  : null,
              isHintAvailable: !isComplete && ex != null && ex.hint.isNotEmpty,
              actionLabel: actionLabel,
              isActionEnabled: actionEnabled,
              onComplete: _onPrimaryAction,
              child: ex == null
                  ? Center(
                      child: Text(
                        context.tr(
                          'antonym_search_ui.practice_empty',
                          fallback: 'No practice exercises available.',
                        ),
                      ),
                    )
                  : VocabularyScrollbar(
                      controller: _scrollController,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 12.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_controller.showHint.value &&
                                ex.hint.isNotEmpty) ...[
                              AntonymTranslatableArea(
                                textToTranslate: ex.hint,
                                primaryColor: isDark
                                    ? AppColors.amber400
                                    : AppColors.amber600,
                                buttonSize: 17,
                                builder:
                                    (
                                      context,
                                      translateAction,
                                      translatedBanner,
                                    ) => Container(
                                      padding: EdgeInsets.all(12.w),
                                      decoration: BoxDecoration(
                                        color: AppColors.amber500.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          12.r,
                                        ),
                                        border: Border.all(
                                          color: AppColors.amber500.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  ex.hint,
                                                  softWrap: true,
                                                  style: TextStyle(
                                                    fontFamily: 'Outfit',
                                                    fontSize: 13.sp,
                                                    fontWeight: FontWeight.w600,
                                                    color: isDark
                                                        ? AppColors.amber200
                                                        : AppColors.amber900,
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 6.w),
                                              TtsSpeakerButtonWidget(
                                                text: ex.hint,
                                                color: isDark
                                                    ? AppColors.amber400
                                                    : AppColors.amber600,
                                                size: 14,
                                              ),
                                              SizedBox(width: 4.w),
                                              translateAction,
                                            ],
                                          ),
                                          ?translatedBanner,
                                        ],
                                      ),
                                    ),
                              ),
                              SizedBox(height: 12.h),
                            ],
                            if (ex.isStoryReverser)
                              ListenableBuilder(
                                listenable: Listenable.merge([
                                  _controller.activeSlotId,
                                  _controller.solvedSlots,
                                  _controller.storyShakeCount,
                                ]),
                                builder: (context, _) =>
                                    PracticeStoryReverserView(
                                      exercise: ex,
                                      activeSlotId:
                                          _controller.activeSlotId.value,
                                      solvedSlots:
                                          _controller.solvedSlots.value,
                                      shakeCount:
                                          _controller.storyShakeCount.value,
                                      isComplete: isComplete,
                                      onSelectSlot: _controller.selectStorySlot,
                                      onPickOption:
                                          _controller.pickStoryReplacement,
                                      onSpeakStory: () => _controller.speak(
                                        _controller.buildCompletedStoryText(ex),
                                      ),
                                    ),
                              )
                            else
                              ListenableBuilder(
                                listenable: Listenable.merge([
                                  _controller.activeDialogueSlot,
                                  _controller.lockedDialogueIndices,
                                  _controller.dialogueShakeCount,
                                ]),
                                builder: (context, _) =>
                                    PracticeCounterDialogueView(
                                      exercise: ex,
                                      placedWords:
                                          _controller.placedWords.value,
                                      activeSlotIndex:
                                          _controller.activeDialogueSlot.value,
                                      lockedIndices: _controller
                                          .lockedDialogueIndices
                                          .value,
                                      shakeCount:
                                          _controller.dialogueShakeCount.value,
                                      isComplete: isComplete,
                                      onTapPoolWord: _controller.tapPoolWord,
                                      onSelectSlot:
                                          _controller.selectDialogueSlot,
                                      onSpeakLine: _controller.speak,
                                      onSpeakReply: () => _controller.speak(
                                        _controller.buildCompletedDialogueText(
                                          ex,
                                        ),
                                      ),
                                    ),
                              ),
                            ListenableBuilder(
                              listenable: Listenable.merge([
                                _controller.feedbackMessage,
                                _controller.feedbackIsSuccess,
                              ]),
                              builder: (context, _) {
                                final msg = _controller.feedbackMessage.value;
                                if (msg == null || msg.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                final ok = _controller.feedbackIsSuccess.value;
                                final accent = ok
                                    ? AppColors.emerald500
                                    : AppColors.rose500;
                                return Padding(
                                  padding: EdgeInsets.only(top: 14.h),
                                  child: AntonymTranslatableArea(
                                    textToTranslate: msg,
                                    primaryColor: accent,
                                    buttonSize: 17,
                                    builder:
                                        (
                                          context,
                                          translateAction,
                                          translatedBanner,
                                        ) => Container(
                                          padding: EdgeInsets.all(14.w),
                                          decoration: BoxDecoration(
                                            color: accent.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              14.r,
                                            ),
                                            border: Border.all(
                                              color: accent.withValues(
                                                alpha: 0.35,
                                              ),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Icon(
                                                    ok
                                                        ? Icons
                                                              .check_circle_rounded
                                                        : Icons
                                                              .info_outline_rounded,
                                                    color: accent,
                                                    size: 20.r,
                                                  ),
                                                  SizedBox(width: 10.w),
                                                  Expanded(
                                                    child: Text(
                                                      msg,
                                                      softWrap: true,
                                                      style: TextStyle(
                                                        fontFamily: 'Outfit',
                                                        fontSize: 13.5.sp,
                                                        height: 1.4,
                                                        color: isDark
                                                            ? Colors.white
                                                            : AppColors
                                                                  .slate900,
                                                      ),
                                                    ),
                                                  ),
                                                  SizedBox(width: 6.w),
                                                  TtsSpeakerButtonWidget(
                                                    text: msg,
                                                    color: accent,
                                                    size: 16,
                                                  ),
                                                  SizedBox(width: 4.w),
                                                  translateAction,
                                                ],
                                              ),
                                              ?translatedBanner,
                                            ],
                                          ),
                                        ),
                                  ),
                                );
                              },
                            ),
                            SizedBox(height: 16.h),
                          ],
                        ),
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}
