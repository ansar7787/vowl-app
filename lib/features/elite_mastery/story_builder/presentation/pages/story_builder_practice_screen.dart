import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import '../widgets/story_doctor_board.dart';
import '../widgets/story_practice_header_card.dart';
import '../widgets/story_translate_bar.dart';

/// Fresh Practice Phase screen for Story Builder ("Story Doctor").
class StoryBuilderPracticeScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onOverrideComplete;

  const StoryBuilderPracticeScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onOverrideComplete,
  });

  @override
  State<StoryBuilderPracticeScreen> createState() =>
      _StoryBuilderPracticeScreenState();
}

class _StoryBuilderPracticeScreenState
    extends State<StoryBuilderPracticeScreen> {
  final ScrollController _scrollController = ScrollController();

  final ValueNotifier<bool> _isLoading = ValueNotifier(true);
  final ValueNotifier<String?> _errorMessage = ValueNotifier(null);
  final ValueNotifier<int> _exerciseIndex = ValueNotifier(0);
  final ValueNotifier<bool> _isGlitchPicked = ValueNotifier(false);
  final ValueNotifier<bool> _isHealed = ValueNotifier(false);
  final ValueNotifier<List<String>> _healedLines = ValueNotifier(const []);
  final ValueNotifier<String?> _coachingMessage = ValueNotifier(null);
  final ValueNotifier<bool> _showHint = ValueNotifier(false);
  final ValueNotifier<int> _shakeCount = ValueNotifier(0);
  final ValueNotifier<int> _streak = ValueNotifier(0);
  final ValueNotifier<Set<int>> _checkedSafeLines = ValueNotifier(const {});
  bool _hadMistakeThisStory = false;

  List<PracticeStoryItem> _items = const [];

  @override
  void initState() {
    super.initState();
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
    _loadCurriculum();
  }

  @override
  void dispose() {
    ElitePhaseHelper.stopAudio();
    _scrollController.dispose();
    _isLoading.dispose();
    _errorMessage.dispose();
    _exerciseIndex.dispose();
    _isGlitchPicked.dispose();
    _isHealed.dispose();
    _healedLines.dispose();
    _coachingMessage.dispose();
    _showHint.dispose();
    _shakeCount.dispose();
    _streak.dispose();
    _checkedSafeLines.dispose();
    super.dispose();
  }

  Future<void> _loadCurriculum() async {
    _isLoading.value = true;
    _errorMessage.value = null;
    try {
      final rawQuests = await ElitePhaseHelper.loadQuests(
        gameType: 'storyBuilder',
        phase: 'practice',
        level: widget.level,
        assetLoader: widget.assetLoader,
      );
      final parsed = rawQuests
          .map((q) => PracticeStoryItem.fromJson(q, widget.level))
          .where((item) => item.brokenStory.length >= 2)
          .toList();
      if (!mounted) return;
      if (parsed.isEmpty) {
        _errorMessage.value =
            'No practice stories are available for this level yet.';
        _isLoading.value = false;
        return;
      }
      _items = parsed;
      _resetForExercise(0);
      _isLoading.value = false;
    } catch (_) {
      if (!mounted) return;
      _errorMessage.value =
          'Could not load practice stories right now. Please try again.';
      _isLoading.value = false;
    }
  }

  void _resetForExercise(int index) {
    _exerciseIndex.value = index;
    _isGlitchPicked.value = false;
    _isHealed.value = false;
    _healedLines.value = const [];
    _coachingMessage.value = null;
    _showHint.value = false;
    _checkedSafeLines.value = const {};
    _hadMistakeThisStory = false;
  }

  void _onLineTap(int index) {
    if (_isHealed.value || _isGlitchPicked.value) return;
    final item = _items[_exerciseIndex.value];
    if (index == item.glitchedIndex) {
      ElitePhaseHelper.playAnswerFeedback(true);
      _coachingMessage.value = null;
      _isGlitchPicked.value = true;
    } else {
      _hadMistakeThisStory = true;
      _streak.value = 0;
      final alreadyChecked = _checkedSafeLines.value.contains(index);
      _checkedSafeLines.value = {..._checkedSafeLines.value, index};
      if (alreadyChecked) {
        ElitePhaseHelper.playSelectionHaptic();
      } else {
        ElitePhaseHelper.playAnswerFeedback(false);
        _shakeCount.value++;
      }
      _coachingMessage.value = (index >= 0 && index < item.lineFeedback.length)
          ? item.lineFeedback[index]
          : 'That line fits right where it is — check the remaining lines.';
    }
  }

  void _onGapTap(int gapIndex) {
    if (_isHealed.value || !_isGlitchPicked.value) return;
    final item = _items[_exerciseIndex.value];
    final result = StoryBuilderController.applyDoctorGap(item, gapIndex);
    if (result.isHealed) {
      ElitePhaseHelper.playAnswerFeedback(true);
      _coachingMessage.value = null;
      _healedLines.value = result.resultLines;
      _isHealed.value = true;
      _streak.value = _hadMistakeThisStory ? 1 : _streak.value + 1;
    } else {
      _hadMistakeThisStory = true;
      _streak.value = 0;
      ElitePhaseHelper.playAnswerFeedback(false);
      _shakeCount.value++;
      _coachingMessage.value =
          'Almost! Check the timing or pronoun flow around position ${gapIndex + 1} and try another spot.';
    }
  }

  void _onContinue() {
    if (!_isHealed.value) return;
    ElitePhaseHelper.stopAudio();
    ElitePhaseHelper.playStepFeedback();
    if (_exerciseIndex.value < _items.length - 1) {
      _resetForExercise(_exerciseIndex.value + 1);
      ElitePhaseHelper.resetScroll(context, _scrollController);
    } else {
      ElitePhaseHelper.completePhase(
        context,
        gameType: 'storyBuilder',
        level: widget.level,
        phase: 'practice',
        onOverrideComplete: widget.onOverrideComplete,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _isLoading,
        _errorMessage,
        _exerciseIndex,
        _isHealed,
      ]),
      builder: (context, _) {
        final isLoading = _isLoading.value;
        final error = _errorMessage.value;
        final index = _exerciseIndex.value;
        final hasItems = _items.isNotEmpty && error == null;
        final item = hasItems ? _items[index] : null;
        final isHealed = _isHealed.value;
        final isLast = hasItems && index >= _items.length - 1;

        return PracticePhaseScaffold(
          title: 'Story Builder',
          gameType: 'storyBuilder',
          level: widget.level,
          currentExerciseIndex: index,
          totalExercises: hasItems ? _items.length : 1,
          isLoading: isLoading,
          isHintAvailable:
              hasItems && !isHealed && item != null && item.hint.isNotEmpty,
          onHint: () {
            ElitePhaseHelper.playSelectionHaptic();
            _showHint.value = !_showHint.value;
          },
          isActionEnabled: hasItems && isHealed,
          actionLabel: !hasItems
              ? 'Fix the story'
              : (!isHealed
                    ? 'Fix the story first'
                    : (isLast ? 'Start Challenge' : 'Next Story')),
          onComplete: _onContinue,
          child: _buildBody(
            context: context,
            isLoading: isLoading,
            error: error,
            item: item,
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required bool isLoading,
    required String? error,
    required PracticeStoryItem? item,
  }) {
    if (isLoading) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          children: [
            ShimmerLoading.rounded(
              width: double.infinity,
              height: 80.h,
              borderRadius: 16,
            ),
            SizedBox(height: 14.h),
            for (var i = 0; i < 4; i++) ...[
              ShimmerLoading.rounded(
                width: double.infinity,
                height: 60.h,
                borderRadius: 14,
              ),
              SizedBox(height: 10.h),
            ],
          ],
        ),
      );
    }

    if (error != null || item == null) {
      return GameErrorView(
        message: error ?? 'Could not load practice stories.',
        onRetry: _loadCurriculum,
      );
    }

    return PhaseScrollbar(
      controller: _scrollController,
      category: 'elite_mastery',
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([
                _streak,
                _isGlitchPicked,
                _isHealed,
              ]),
              builder: (context, _) => StoryPracticeHeaderCard(
                item: item,
                streak: _streak.value,
                isGlitchPicked: _isGlitchPicked.value,
                isHealed: _isHealed.value,
              ),
            ),
            SizedBox(height: 12.h),
            ValueListenableBuilder<bool>(
              valueListenable: _showHint,
              builder: (context, showHint, _) {
                if (!showHint || _isHealed.value || item.hint.trim().isEmpty) {
                  return const SizedBox.shrink();
                }
                return Container(
                  key: const Key('practice_hint_banner'),
                  margin: EdgeInsets.only(bottom: 12.h),
                  padding: EdgeInsets.all(12.r),
                  decoration: ElitePhaseHelper.cardDecoration(
                    context,
                    borderAccent: AppColors.indigo500,
                    radius: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.hint,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          color: ElitePhaseHelper.primaryInk(context),
                          height: 1.4,
                        ),
                      ),
                      StoryTranslateBar(
                        text: item.hint,
                        label: 'Translate hint',
                      ),
                    ],
                  ),
                );
              },
            ),
            ListenableBuilder(
              listenable: Listenable.merge([
                _isGlitchPicked,
                _isHealed,
                _healedLines,
                _coachingMessage,
                _shakeCount,
                _checkedSafeLines,
              ]),
              builder: (context, _) => StoryDoctorBoard(
                item: item,
                isGlitchPicked: _isGlitchPicked.value,
                isHealed: _isHealed.value,
                healedLines: _healedLines.value,
                checkedSafeLines: _checkedSafeLines.value,
                coachingMessage: _coachingMessage.value,
                shakeCount: _shakeCount.value,
                onLineTap: _onLineTap,
                onGapTap: _onGapTap,
                onListenHealed: () => ElitePhaseHelper.playAudio(
                  _healedLines.value.join(' '),
                  speed: 0.44,
                ),
              ),
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }
}
