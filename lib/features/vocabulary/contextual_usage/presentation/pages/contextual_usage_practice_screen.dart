import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/phases/phase_progress_recorder.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/game_scrollbar.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_audio_controls.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/practice_bucket_sorter.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/practice_seam_pin_card.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/weak_pairs_review_card.dart';

/// Practice Phase Screen for Contextual Usage ("Guided Practice").
class ContextualUsagePracticeScreen extends StatefulWidget {
  final int level;
  final List<ContextualUsagePracticeItem>? initialItems;
  final Future<List<ContextualUsagePracticeItem>> Function(int level)? loader;
  final Future<bool> Function(String assetPath)? assetAudioPlayer;

  const ContextualUsagePracticeScreen({
    super.key,
    required this.level,
    this.initialItems,
    this.loader,
    this.assetAudioPlayer,
  });

  @override
  State<ContextualUsagePracticeScreen> createState() =>
      _ContextualUsagePracticeScreenState();
}

class _ContextualUsagePracticeScreenState
    extends State<ContextualUsagePracticeScreen> {
  late final ContextualUsagePhaseController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    preWarmContextTts(locale: 'en-US');
    _controller = ContextualUsagePhaseController(level: widget.level);
    _controller.loadPractice(
      initialItems: widget.initialItems,
      loader: widget.loader,
    );
  }

  @override
  void dispose() {
    _stopTts();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _stopTts() {
    TtsSpeakerButtonWidget.stopAll();
  }

  Future<void> _speakOrStop(String text, {String? audioAsset}) =>
      playOrToggleContextAudio(
        text: text,
        slow: _controller.slowSpeechMode.value,
        audioAsset: audioAsset,
        assetAudioPlayer: widget.assetAudioPlayer,
      );

  void _haptic({required bool success}) {
    if (!di.sl.isRegistered<HapticService>()) return;
    try {
      if (success) {
        di.sl<HapticService>().success();
      } else {
        di.sl<HapticService>().error();
      }
    } catch (_) {}
  }

  void _onContinue() {
    _stopTts();
    if (_controller.currentIndex.value < _controller.practiceItems.length - 1) {
      _controller.advancePracticeExercise();
      return;
    }

    PhaseProgressRecorder.recordPhaseCompleted(
      context,
      gameType: 'contextualUsage',
      level: widget.level,
      phase: 'practice',
    );
    context.pushReplacement(
      '/game?category=vocabulary&gameType=contextualUsage&level=${widget.level}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final practiceTitle = context.tr(
      'contextual_usage_ui.practice_title',
      fallback: 'Guided Practice',
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, loading, _) {
        if (loading) {
          return PracticePhaseScaffold(
            title: practiceTitle,
            gameType: 'contextualUsage',
            level: widget.level,
            currentExerciseIndex: 0,
            totalExercises: 1,
            isLoading: true,
            isActionEnabled: false,
            onComplete: () {},
            child: const GameShimmerLoading(
              primaryColor: AppColors.amber500,
              includeHeader: false,
              includeFooter: false,
            ),
          );
        }

        return ValueListenableBuilder<String?>(
          valueListenable: _controller.errorMessage,
          builder: (context, error, _) {
            if (error != null || _controller.practiceItems.isEmpty) {
              return PracticePhaseScaffold(
                title: practiceTitle,
                gameType: 'contextualUsage',
                level: widget.level,
                currentExerciseIndex: 0,
                totalExercises: 1,
                isActionEnabled: false,
                onComplete: () {},
                child: GameErrorView(
                  message:
                      error ??
                      context.tr(
                        'contextual_usage_ui.no_practice_available',
                        fallback: 'No practice questions available.',
                      ),
                  primaryColor: AppColors.amber500,
                  onRetry: () => _controller.loadPractice(
                    initialItems: widget.initialItems,
                    loader: widget.loader,
                  ),
                ),
              );
            }

            return ListenableBuilder(
              listenable: Listenable.merge([
                _controller.currentIndex,
                _controller.sortCardIndex,
                _controller.activeSortCards,
                _controller.hintActive,
                _controller.shakeCount,
                _controller.coachFeedback,
                _controller.coachIsPositive,
                _controller.selectedSeamWord,
                _controller.isSeamCompleted,
                _controller.isRecallMode,
                _controller.slowSpeechMode,
                _controller.weakPairs,
              ]),
              builder: (context, _) {
                final items = _controller.practiceItems;
                final idx = _controller.currentIndex.value;
                final item = items[idx];
                final activeSortCards =
                    _controller.activeSortCards.value.isNotEmpty
                    ? _controller.activeSortCards.value
                    : item.sortCards;
                final allSorted =
                    _controller.sortCardIndex.value >= activeSortCards.length;
                final canContinue =
                    allSorted && _controller.isSeamCompleted.value;
                final isLast = idx >= items.length - 1;

                return PracticePhaseScaffold(
                  title: practiceTitle,
                  gameType: 'contextualUsage',
                  level: widget.level,
                  currentExerciseIndex: idx,
                  totalExercises: items.length,
                  isHintAvailable:
                      !canContinue && !_controller.hintActive.value,
                  onHint: () {
                    if (di.sl.isRegistered<HapticService>()) {
                      try {
                        di.sl<HapticService>().selection();
                      } catch (_) {}
                    }
                    _controller.revealPracticeHint();
                  },
                  actionLabel: isLast
                      ? context.tr(
                          'contextual_usage_ui.action_enter_mastery',
                          fallback: 'Start Challenge',
                        )
                      : context.tr(
                          'contextual_usage_ui.action_next_drill',
                          args: ['${idx + 1}', '${items.length}'],
                          fallback: 'Next (${idx + 1}/${items.length})',
                        ),
                  isActionEnabled: canContinue,
                  onComplete: () {
                    if (!canContinue) return;
                    _onContinue();
                  },
                  child: GameScrollbar(
                    controller: _scrollController,
                    thumbColor: CategoryColors.forCategory(
                      'vocabulary',
                    ).withValues(alpha: 0.55),
                    thickness: 3.5.w,
                    child: SingleChildScrollView(
                      key: const Key('contextual_usage_practice_scroll'),
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 12.h,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_controller.weakPairs.value.isNotEmpty)
                            WeakPairsReviewCard(
                              entries: _controller.weakPairs.value,
                              isDark: isDark,
                              onMarkReviewed: _controller.markWeakPairReviewed,
                              onSpeakExample: (text) => _speakOrStop(text),
                            ),
                          PracticeBucketSorter(
                            buckets: item.buckets,
                            sortCards: activeSortCards,
                            activeCardIndex: _controller.sortCardIndex.value,
                            hintActive:
                                _controller.hintActive.value && !allSorted,
                            shakeCount: allSorted
                                ? 0
                                : _controller.shakeCount.value,
                            isDark: isDark,
                            onBucketSelected: (bucketId) {
                              final ok = _controller.submitSortBucket(
                                item,
                                bucketId,
                              );
                              _haptic(success: ok);
                            },
                          ),
                          if (_controller.coachFeedback.value != null) ...[
                            SizedBox(height: 12.h),
                            _CoachBanner(
                              message: _controller.coachFeedback.value!,
                              isPositive: _controller.coachIsPositive.value,
                              isDark: isDark,
                            ),
                          ],
                          if (allSorted) ...[
                            SizedBox(height: 14.h),
                            PracticeSeamPinCard(
                              key: ValueKey('seam_item_${item.id}'),
                              seam: item.seamChallenge,
                              selectedWord: _controller.selectedSeamWord.value,
                              isCompleted: _controller.isSeamCompleted.value,
                              hintActive: _controller.hintActive.value,
                              shakeCount: _controller.shakeCount.value,
                              isSlowSpeech: _controller.slowSpeechMode.value,
                              isRecallMode: _controller.isRecallMode.value,
                              isDark: isDark,
                              onOptionSelected: (opt) {
                                final ok = _controller.submitSeamOption(
                                  item,
                                  opt,
                                );
                                _haptic(success: ok);
                              },
                              onToggleRecallMode: _controller.toggleRecallMode,
                              onToggleSlowSpeech: _controller.toggleSlowSpeech,
                              onSpeak: () => _speakOrStop(
                                item.audioSentence,
                                audioAsset: item.audioAsset,
                              ),
                            ),
                          ],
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
      },
    );
  }
}

class _CoachBanner extends StatelessWidget {
  final String message;
  final bool isPositive;
  final bool isDark;

  const _CoachBanner({
    required this.message,
    required this.isPositive,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isPositive ? AppColors.emerald500 : AppColors.rose500;
    return Container(
      key: const Key('practice_coach_banner'),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isPositive
                    ? Icons.check_circle_rounded
                    : Icons.tips_and_updates_rounded,
                color: accent,
                size: 18.r,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  message,
                  softWrap: true,
                  style: ContextualUsageTokens.body(
                    isDark ? Colors.white : AppColors.slate900,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          ContextTranslateBar(
            key: ValueKey('practice_coach_translate_${message.hashCode}'),
            originalText: message,
            accentColor: accent,
          ),
        ],
      ),
    );
  }
}
