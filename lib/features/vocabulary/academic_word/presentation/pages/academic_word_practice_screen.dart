import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/phases/phase_progress_recorder.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_repository.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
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
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<int> _shakeCount = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _controller = AcademicWordPracticeController(
      repository:
          widget.repository ??
          (widget.bundle == null
              ? null
              : AssetAcademicWordRepository(
                  assetLoader: widget.bundle!.loadString,
                )),
      loader: widget.loader,
    );
    _controller.load(widget.level);
  }

  @override
  void dispose() {
    _shakeCount.dispose();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
  }

  void _hapticOutcome(bool passed) {
    if (!di.sl.isRegistered<HapticService>()) return;
    passed ? di.sl<HapticService>().success() : di.sl<HapticService>().error();
  }

  void _handlePrimaryAction() {
    final hasChecked = _controller.hasChecked.value;
    final isCorrect = _controller.isCorrect.value;

    if (!hasChecked) {
      final passed = _controller.checkAnswer();
      _hapticOutcome(passed);
      if (!passed) {
        _shakeCount.value = _shakeCount.value + 1;
      }
      return;
    }

    if (!isCorrect) {
      _hapticSelection();
      _controller.retryCurrentExercise();
      return;
    }

    final list = _controller.exercises.value;
    if (_controller.currentIndex.value < list.length - 1) {
      _hapticSelection();
      _controller.nextExercise();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }

    _finishPracticePhase();
  }

  void _finishPracticePhase() {
    PhaseProgressRecorder.recordPhaseCompleted(
      context,
      gameType: AcademicWordConstants.gameType,
      level: widget.level,
      phase: 'practice',
    );
    if (widget.onPhaseComplete != null) {
      widget.onPhaseComplete!();
      return;
    }
    context.pushReplacement(
      '/game?category=${AcademicWordConstants.category}'
      '&gameType=${AcademicWordConstants.gameType}&level=${widget.level}',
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
          actionLabel = isLast ? 'Enter Mastery Arena' : 'Next Exercise';
          isActionEnabled = true;
        }

        return PracticePhaseScaffold(
          title: 'Academic Precision Lab',
          gameType: AcademicWordConstants.gameType,
          level: widget.level,
          currentExerciseIndex: idx,
          totalExercises: list.isEmpty ? 1 : list.length,
          isHintAvailable: !isLoading && ex != null && ex.hint.isNotEmpty,
          onHint: () {
            _hapticSelection();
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
      return GameShimmerLoading(
        key: const Key('academic_practice_shimmer'),
        primaryColor: primaryColor,
      );
    }

    if (error != null || ex == null) {
      return GameErrorView(
        key: const Key('academic_practice_error'),
        message: error ?? 'Could not load practice exercises.',
        onRetry: () => _controller.load(widget.level),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final feedback = _controller.feedbackMessage.value;
    final hasChecked = _controller.hasChecked.value;
    final isCorrect = _controller.isCorrect.value;

    return SingleChildScrollView(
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
                    'EXERCISE ${idx + 1} OF $total',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: primaryColor,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(
                        alpha: isDark ? 0.16 : 0.09,
                      ),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      '${ex.word} • ${ex.academicField}',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                      ),
                    ),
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
                title: 'HINT',
                message: ex.hint,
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
                    ? (isCorrect ? 'WELL DONE' : 'TRY AGAIN')
                    : 'RADAR CLUE',
                message: feedback,
              ),
            ],
            SizedBox(height: 16.h),
          ],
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
            _hapticSelection();
            _controller.selectChip(chip);
          },
          onScenarioTap: (scenarioKey) {
            _hapticSelection();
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
            _hapticSelection();
            _controller.tapAvailableChunk(i);
          },
          onRemoveAt: (pos) {
            _hapticSelection();
            _controller.removeAssembledChunkAt(pos);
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
            _hapticOutcome(spotted);
            if (!spotted) {
              _shakeCount.value = _shakeCount.value + 1;
            }
          },
          onRepairTap: (repair) {
            _hapticSelection();
            _controller.selectRepairOption(repair);
          },
        );
    }
  }
}
