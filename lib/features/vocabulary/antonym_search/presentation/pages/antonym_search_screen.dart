import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_mastery_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_feedback_summary.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_pair_board_grid.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_solved_pairs_strip.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_weak_vault_sheet.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';

/// Mastery phase screen for Antonym Search: Speed Pair Board Blitz.
class AntonymSearchScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const AntonymSearchScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.antonymSearch,
  });

  @override
  State<AntonymSearchScreen> createState() => _AntonymSearchScreenState();
}

class _AntonymSearchScreenState extends State<AntonymSearchScreen>
    with
        GameScreenMixin<AntonymSearchScreen>,
        VocabularyGameScreenMixin<AntonymSearchScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) => context.tr(
    'antonym_search_ui.mastery_completion_title',
    fallback: 'LEVEL COMPLETE!',
  );

  late final AntonymMasteryController _controller;
  VocabularyQuest? _lastQuest;

  @override
  void initState() {
    super.initState();
    _controller = AntonymMasteryController();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    initVocabularyGame();
  }

  @override
  void dispose() {
    _controller.dispose();
    disposeVocabularyGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    if (_lastQuest != null) {
      _controller.loadQuest(_lastQuest!, forceReset: true);
    }
  }

  void _handleBoardCleared() {
    timerKey?.currentState?.stop();
    submitCorrectAnswer();
  }

  void _handleMismatch(VocabularyQuest quest, String first, String second) {
    submitWrongAnswer(quest: quest, userAnswer: '$first ↔ $second');
  }

  void _handleTimeUp(VocabularyQuest quest) {
    if (isAnsweredNotifier.value) return;
    _controller.lockOnTimeout();
    submitWrongAnswer(quest: quest, userAnswer: 'TIME_UP');
  }

  Future<void> _openWeakVaultSheet() async {
    onGamePaused();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetCtx) => ValueListenableBuilder(
        valueListenable: _controller.weakPairs,
        builder: (context, entries, _) => MasteryWeakVaultSheet(
          entries: entries,
          onSpeakPair: _controller.speak,
          onDismissPair: (l, r) => _controller.dismissWeakPair(l, r),
        ),
      ),
    );
    if (mounted) {
      onGameResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);
    final timerSeconds = widget.level >= 100 ? 30 : 24;

    return BlocConsumer<VocabularyBloc, VocabularyState>(
      listenWhen: (prev, curr) {
        if (curr is VocabularyLoading) return true;
        return vocabularyListenWhen(prev, curr);
      },
      listener: (context, state) {
        if (state is VocabularyLoading) {
          // Ensure Pause -> Restart on question 0 forces a clean board + timer reset.
          lastProcessedIndex = -1;
          _lastQuest = null;
          _controller.resetSession();
          return;
        }
        onVocabularyStateChanged(context, state);
      },
      builder: (context, state) {
        if (state is VocabularyLoaded) {
          final current = state.currentQuestOrNull;
          if (current != null) {
            _lastQuest = current;
            _controller.loadQuest(current);
          }
        }

        final quest = (state is VocabularyLoaded)
            ? state.currentQuestOrNull
            : _lastQuest;

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
          ]),
          builder: (context, _) {
            return VocabularyBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              isAnswered: isAnsweredNotifier.value,
              isCorrect: isCorrectNotifier.value,
              isFinalFailure: state is VocabularyLoaded
                  ? state.isFinalFailure
                  : false,
              showConfetti: showConfettiNotifier.value,
              hasStage2: false,
              onContinue: dispatchNextQuestion,
              onHint: _controller.activateHint,
              onPause: onGamePaused,
              onResume: onGameResumed,
              useScrolling: false,
              disablePadding: true,
              customFeedbackBuilder: (context, feedbackQuest, isCorrect) {
                if (isCorrect != true) return null;
                final pairs = AntonymMasteryController.extractPairs(
                  feedbackQuest,
                );
                return MasteryFeedbackSummary(
                  pairs: pairs,
                  onSpeakPair: _controller.speak,
                );
              },
              child: quest == null
                  ? GameShimmerLoading(primaryColor: theme.primaryColor)
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxHeight < 460;

                        return SingleChildScrollView(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: isCompact ? 8.h : 12.h,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SpeedChallengeTimer(
                                key: timerKey,
                                durationSeconds: timerSeconds,
                                primaryColor: theme.primaryColor,
                                onTimeUp: () => _handleTimeUp(quest),
                              ),
                              SizedBox(height: isCompact ? 8.h : 12.h),

                              // ── Live Tactical Challenge Banner ──────────
                              ValueListenableBuilder<String?>(
                                valueListenable: _controller.selectedWord,
                                builder: (context, selected, _) {
                                  final hasSelected =
                                      selected != null && selected.isNotEmpty;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w,
                                      vertical: isCompact ? 8.h : 10.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: hasSelected
                                          ? theme.primaryColor.withValues(
                                              alpha: isDark ? 0.2 : 0.1,
                                            )
                                          : (isDark
                                                ? AppColors.slate900
                                                : Colors.white),
                                      borderRadius: BorderRadius.circular(14.r),
                                      border: Border.all(
                                        color: hasSelected
                                            ? theme.primaryColor
                                            : theme.primaryColor.withValues(
                                                alpha: 0.35,
                                              ),
                                        width: hasSelected ? 1.8 : 1.2,
                                      ),
                                    ),
                                    child: Text(
                                      hasSelected
                                          ? context.tr(
                                              'antonym_search_ui.mastery_target_prompt',
                                              args: [selected],
                                              fallback:
                                                  'Find the exact opposite of "$selected"',
                                            )
                                          : context.tr(
                                              'antonym_search_ui.mastery_default_banner',
                                              fallback:
                                                  'Tap two words on the board that mean the exact opposite',
                                            ),
                                      textAlign: TextAlign.center,
                                      softWrap: true,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: isCompact ? 12.5.sp : 13.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: hasSelected
                                            ? (isDark
                                                  ? Colors.white
                                                  : theme.primaryColor)
                                            : (isDark
                                                  ? Colors.white
                                                  : AppColors.slate900),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              SizedBox(height: isCompact ? 8.h : 12.h),

                              // ── Streak, Audio Toggle & Vault HUD Strip ──
                              ListenableBuilder(
                                listenable: Listenable.merge([
                                  _controller.comboStreak,
                                  _controller.totalPairsCount,
                                  _controller.solvedPairs,
                                  _controller.isTileVoiceEnabled,
                                  _controller.weakPairs,
                                ]),
                                builder: (context, _) =>
                                    MasterySolvedPairsStrip(
                                      comboStreak:
                                          _controller.comboStreak.value,
                                      totalPairs:
                                          _controller.totalPairsCount.value,
                                      solvedPairs:
                                          _controller.solvedPairs.value,
                                      primaryColor: theme.primaryColor,
                                      isTileVoiceEnabled:
                                          _controller.isTileVoiceEnabled.value,
                                      onToggleVoice:
                                          _controller.toggleTileVoice,
                                      weakPairsCount:
                                          _controller.weakPairs.value.length,
                                      onOpenVault: _openWeakVaultSheet,
                                    ),
                              ),
                              SizedBox(height: isCompact ? 10.h : 14.h),

                              // ── Speed Pair Board Grid ───────────────────
                              ListenableBuilder(
                                listenable: Listenable.merge([
                                  _controller.boardWords,
                                  _controller.boardCues,
                                  _controller.reviewHighlightWords,
                                  _controller.selectedWord,
                                  _controller.solvedWords,
                                  _controller.hintHighlightedWords,
                                  _controller.matchFlashWords,
                                  _controller.mismatchFlashWords,
                                  _controller.shakeCount,
                                ]),
                                builder: (context, _) => MasteryPairBoardGrid(
                                  words: _controller.boardWords.value,
                                  wordCues: _controller.boardCues.value,
                                  reviewWords:
                                      _controller.reviewHighlightWords.value,
                                  selectedWord: _controller.selectedWord.value,
                                  solvedWords: _controller.solvedWords.value,
                                  hintWords:
                                      _controller.hintHighlightedWords.value,
                                  matchFlashWords:
                                      _controller.matchFlashWords.value,
                                  mismatchFlashWords:
                                      _controller.mismatchFlashWords.value,
                                  shakeCount: _controller.shakeCount.value,
                                  primaryColor: theme.primaryColor,
                                  isCompact: isCompact,
                                  onTapWord: (word) => _controller.onTileTapped(
                                    word,
                                    onBoardCleared: _handleBoardCleared,
                                    onMismatch: (first, second) =>
                                        _handleMismatch(quest, first, second),
                                  ),
                                ),
                              ),

                              // ── Inline Hint / Mismatch Clue Banner ──────
                              ValueListenableBuilder<String?>(
                                valueListenable: _controller.statusBanner,
                                builder: (context, banner, _) {
                                  if (banner == null || banner.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: EdgeInsets.only(top: 10.h),
                                    child: Text(
                                      banner,
                                      textAlign: TextAlign.center,
                                      softWrap: true,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.5.sp,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.amber200
                                            : AppColors.amber900,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              SizedBox(height: 16.h),
                            ],
                          ),
                        );
                      },
                    ),
            );
          },
        );
      },
    );
  }
}
