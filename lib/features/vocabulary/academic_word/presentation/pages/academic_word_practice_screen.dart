import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_progress_store.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_repository.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/academic_word_tts.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/controllers/academic_word_practice_controller.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_practice_case_pairing.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_practice_clause_skeleton.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_practice_logic_radar.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_callout_banner.dart';

/// Practice Phase screen for Academic Word ("Academic Precision Lab").
class AcademicWordPracticeScreen extends StatefulWidget {
  final int level;
  final AssetBundle? bundle;
  final AcademicWordRepository? repository;
  final AcademicPracticeLoader? loader;
  final VoidCallback? onPhaseComplete;

  const AcademicWordPracticeScreen({
    super.key,
    required this.level,
    this.bundle,
    this.repository,
    this.loader,
    this.onPhaseComplete,
  });

  @override
  State<AcademicWordPracticeScreen> createState() =>
      _AcademicWordPracticeScreenState();
}

class _AcademicWordPracticeScreenState
    extends State<AcademicWordPracticeScreen> {
  late final AcademicWordPracticeController _controller;
  late final bool _ownsProgressStore =
      !di.sl.isRegistered<AcademicWordProgressStore>();
  late final AcademicWordProgressStore _progressStore = _ownsProgressStore
      ? AcademicWordProgressStore()
      : di.sl<AcademicWordProgressStore>();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<int> _shakeCount = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _controller = AcademicWordPracticeController(
      repository:
          widget.repository ??
          (widget.bundle != null
              ? AssetAcademicWordRepository(
                  assetLoader: widget.bundle!.loadString,
                )
              : null),
      loader: widget.loader,
    );
    AcademicWordTts.preWarm();
    () async {
      await _progressStore.load();
      await _controller.load(widget.level, progressStore: _progressStore);
    }();
  }

  @override
  void dispose() {
    AcademicWordTts.stop();
    _shakeCount.dispose();
    _scrollController.dispose();
    if (_ownsProgressStore) {
      _progressStore.dispose();
    }
    _controller.dispose();
    super.dispose();
  }

  void _handlePrimaryAction() {
    AcademicWordTts.stop();
    final hasChecked = _controller.hasChecked.value;
    final isCorrect = _controller.isCorrect.value;

    if (!hasChecked) {
      final passed = _controller.checkAnswer();
      AcademicWordTts.hapticOutcome(passed);
      if (!passed) {
        _shakeCount.value = _shakeCount.value + 1;
      }
      return;
    }

    if (!isCorrect) {
      AcademicWordTts.hapticSelection();
      _controller.retryCurrentExercise();
      return;
    }

    final list = _controller.exercises.value;
    if (_controller.currentIndex.value < list.length - 1) {
      AcademicWordTts.hapticSelection();
      _controller.nextExercise();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }

    _finishPracticePhase();
  }

  void _finishPracticePhase() {
    VocabularyPhaseNavigator.completePhase(
      context,
      category: AcademicWordConstants.category,
      gameType: AcademicWordConstants.gameType,
      level: widget.level,
      phase: 'practice',
      onOverrideComplete: widget.onPhaseComplete,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme(
      AcademicWordConstants.category,
      level: widget.level,
    );
    final primaryColor = theme.primaryColor;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.exercises,
        _controller.currentIndex,
        _controller.reviewWords,
        _controller.showHint,
        _controller.hasChecked,
        _controller.isCorrect,
        _controller.feedbackMessage,
        _controller.activeChip,
        _controller.caseAssignments,
        _controller.assembledChunkIndices,
        _controller.tappedTokenIndex,
        _controller.flawSpotted,
        _controller.selectedRepair,
        _shakeCount,
      ]),
      builder: (context, _) {
        final isLoading = _controller.isLoading.value;
        final error = _controller.errorMessage.value;
        final list = _controller.exercises.value;
        final idx = _controller.currentIndex.value;
        final ex = _controller.currentExercise;

        final hasChecked = _controller.hasChecked.value;
        final isCorrect = _controller.isCorrect.value;
        final isLast = idx >= list.length - 1;

        final String actionLabel;
        final bool isActionEnabled;
        if (isLoading || error != null || ex == null) {
          actionLabel = 'Check Answer';
          isActionEnabled = false;
        } else if (!hasChecked) {
          actionLabel = 'Check Answer';
          isActionEnabled = _controller.canCheckCurrent;
        } else if (!isCorrect) {
          actionLabel = 'Try Again';
          isActionEnabled = true;
        } else {
          actionLabel = isLast ? 'Start Challenge' : 'Next Exercise';
          isActionEnabled = true;
        }

        return PracticePhaseScaffold(
          title: 'Sentence Practice',
          gameType: AcademicWordConstants.gameType,
          level: widget.level,
          currentExerciseIndex: idx,
          totalExercises: list.isEmpty ? 1 : list.length,
          isLoading: isLoading,
          isHintAvailable: !isLoading && ex != null && ex.hint.isNotEmpty,
          onHint: () {
            AcademicWordTts.hapticSelection();
            _controller.toggleHint();
          },
          actionLabel: actionLabel,
          isActionEnabled: isActionEnabled,
          onComplete: _handlePrimaryAction,
          child: _buildBody(
            isLoading: isLoading,
            error: error,
            ex: ex,
            idx: idx,
            total: list.length,
            primaryColor: primaryColor,
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required bool isLoading,
    required String? error,
    required AcademicPracticeExercise? ex,
    required int idx,
    required int total,
    required Color primaryColor,
  }) {
    if (isLoading) {
      return VocabularyPhaseShimmer(
        key: const Key('academic_practice_shimmer'),
        primaryColor: primaryColor,
      );
    }

    if (error != null || ex == null) {
      return GameErrorView(
        key: const Key('academic_practice_error'),
        message: error ?? 'Could not load practice exercises.',
        onRetry: () =>
            _controller.load(widget.level, progressStore: _progressStore),
      );
    }

    final feedback = _controller.feedbackMessage.value;
    final hasChecked = _controller.hasChecked.value;
    final isCorrect = _controller.isCorrect.value;

    return VocabularyScrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(
          horizontal: AcademicWordConstants.horizontalPadding.w,
          vertical: 12.h,
        ),
        child: ShakeableWrapper(
        shakeCount: _shakeCount.value,
        offset: 5.0,
        duration: const Duration(milliseconds: 280),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Exercise ${idx + 1} of $total',
                    style: AcademicWordType.label(primaryColor),
                  ),
                ),
                SizedBox(width: 8.w),
                if (_controller.reviewWords.value.contains(
                  ex.word.trim().toLowerCase(),
                )) ...[
                  const AcademicWordBadgePill(
                    key: Key('academic_practice_review_pill'),
                    label: 'Review',
                    color: AcademicWordPalette.flawRose,
                    showBorder: false,
                  ),
                  SizedBox(width: 6.w),
                ],
                Flexible(
                  child: AcademicWordBadgePill(
                    label: '${ex.word} • ${ex.academicField}',
                    color: primaryColor,
                    showBorder: false,
                  ),
                ),
              ],
            ),
            if (_controller.showHint.value && ex.hint.isNotEmpty) ...[
              SizedBox(height: 10.h),
              AcademicWordCalloutBanner(
                key: const Key('academic_practice_hint_banner'),
                icon: Icons.lightbulb_rounded,
                accentColor: AcademicWordPalette.cautionAmber,
                title: 'Hint',
                message: ex.hint,
                enableTranslation: true,
              ),
            ],
            SizedBox(height: 12.h),
            _buildExerciseContent(ex, primaryColor),
            if (feedback != null && feedback.isNotEmpty) ...[
              SizedBox(height: 14.h),
              AcademicWordCalloutBanner(
                key: const Key('academic_practice_feedback_banner'),
                icon: hasChecked
                    ? (isCorrect
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded)
                    : Icons.info_outline_rounded,
                accentColor: hasChecked
                    ? (isCorrect
                          ? AcademicWordPalette.validEmerald
                          : AcademicWordPalette.flawRose)
                    : AcademicWordPalette.cautionAmber,
                title: hasChecked
                    ? (isCorrect ? 'Well Done' : 'Try Again')
                    : 'Look Closely',
                message: feedback,
                enableTranslation: true,
              ),
            ],
            SizedBox(height: 16.h),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildExerciseContent(
    AcademicPracticeExercise ex,
    Color primaryColor,
  ) {
    switch (ex) {
      case CasePairingExercise c:
        return AcademicPracticeCasePairing(
          exercise: c,
          primaryColor: primaryColor,
          activeChip: _controller.activeChip.value,
          assignments: _controller.caseAssignments.value,
          hasChecked: _controller.hasChecked.value,
          isCorrect: _controller.isCorrect.value,
          onChipTap: (chip) {
            AcademicWordTts.hapticSelection();
            _controller.selectChip(chip);
          },
          onScenarioTap: (scenarioKey) {
            AcademicWordTts.hapticSelection();
            _controller.assignScenario(scenarioKey);
          },
        );
      case ClauseSkeletonExercise s:
        return AcademicPracticeClauseSkeleton(
          exercise: s,
          primaryColor: primaryColor,
          shuffledChunks: _controller.shuffledChunks.value,
          assembledIndices: _controller.assembledChunkIndices.value,
          hasChecked: _controller.hasChecked.value,
          isCorrect: _controller.isCorrect.value,
          onAvailableTap: (i) {
            AcademicWordTts.hapticSelection();
            _controller.tapAvailableChunk(i);
          },
          onRemoveAt: (pos) {
            AcademicWordTts.hapticSelection();
            _controller.removeAssembledChunkAt(pos);
          },
          onSpeakSentence: () {
            AcademicWordTts.hapticSelection();
            final text = _controller.assembledChunkIndices.value
                .map((i) => _controller.shuffledChunks.value[i])
                .join(' ');
            AcademicWordTts.speak(text);
          },
        );
      case LogicRadarExercise r:
        return AcademicPracticeLogicRadar(
          exercise: r,
          primaryColor: primaryColor,
          tappedTokenIndex: _controller.tappedTokenIndex.value,
          flawSpotted: _controller.flawSpotted.value,
          selectedRepair: _controller.selectedRepair.value,
          hasChecked: _controller.hasChecked.value,
          isCorrect: _controller.isCorrect.value,
          onTokenTap: (i) {
            final spotted = _controller.tapRadarToken(i);
            AcademicWordTts.hapticOutcome(spotted);
            if (!spotted) {
              _shakeCount.value = _shakeCount.value + 1;
            }
          },
          onRepairTap: (repair) {
            AcademicWordTts.hapticSelection();
            _controller.selectRepairOption(repair);
          },
          onSpeakRepaired: () {
            AcademicWordTts.hapticSelection();
            final repair = _controller.selectedRepair.value;
            final text = r.tokens
                .map((t) => (t.isFlawed && repair != null) ? repair : t.text)
                .join(' ');
            AcademicWordTts.speak(text);
          },
        );
    }
  }
}
