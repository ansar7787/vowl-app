import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive Practice Phase screen for Story Builder ("Plot Architect Gym").
///
/// Engages learners in active narrative ordering, discourse marker prediction,
/// and logical causality validation under immediate pedagogical feedback.
class StoryBuilderPracticeScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;

  const StoryBuilderPracticeScreen({
    super.key,
    required this.level,
    this.assetLoader,
  });

  @override
  State<StoryBuilderPracticeScreen> createState() =>
      _StoryBuilderPracticeScreenState();
}

class _StoryBuilderPracticeScreenState
    extends State<StoryBuilderPracticeScreen> {
  final ScrollController _scrollController = ScrollController();
  int _exerciseIndex = 0;
  int? _selectedOptionIndex;
  bool _isAnswerChecked = false;
  bool _isCorrect = false;
  bool _showHint = false;

  late List<Map<String, dynamic>> _quests;

  @override
  void initState() {
    super.initState();
    _quests = _fallbackQuests;
    ElitePhaseHelper.preWarmTts();
    _loadCurriculum();
  }

  @override
  void dispose() {
    ElitePhaseHelper.stopAudio();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCurriculum() async {
    try {
      final levelQuests = await ElitePhaseHelper.loadQuests(
        gameType: 'storyBuilder',
        phase: 'practice',
        level: widget.level,
        assetLoader: widget.assetLoader,
      );
      if (levelQuests.isNotEmpty && mounted) {
        setState(() {
          _quests = levelQuests;
        });
      }
    } catch (_) {
      // Fallback maintains continuity during testing.
    }
  }

  void _onSelectOption(int index) {
    if (_isAnswerChecked) return;
    ElitePhaseHelper.playSelectionHaptic();
    setState(() {
      _selectedOptionIndex = index;
    });
  }

  void _onCheckAnswer() {
    if (_selectedOptionIndex == null || _isAnswerChecked) return;

    final current =
        _quests.isNotEmpty ? _quests[_exerciseIndex] : _fallbackQuests.first;
    final correctIndex = current['correctAnswerIndex'] as int? ?? 0;
    final isCorrect = _selectedOptionIndex == correctIndex;

    ElitePhaseHelper.playAnswerFeedback(isCorrect);

    setState(() {
      _isAnswerChecked = true;
      _isCorrect = isCorrect;
    });
  }

  void _onContinue() {
    ElitePhaseHelper.playStepFeedback();

    if (_exerciseIndex < _quests.length - 1) {
      setState(() {
        _exerciseIndex++;
        _selectedOptionIndex = null;
        _isAnswerChecked = false;
        _isCorrect = false;
        _showHint = false;
      });
      ElitePhaseHelper.resetScroll(context, _scrollController);
    } else {
      _markCompleteAndNavigate();
    }
  }

  void _markCompleteAndNavigate() {
    ElitePhaseHelper.completePhase(
      context,
      gameType: 'storyBuilder',
      level: widget.level,
      phase: 'practice',
    );
  }

  void _playAudio(String text) => ElitePhaseHelper.playAudio(text);

  @override
  Widget build(BuildContext context) {
    final current = _quests.isNotEmpty ? _quests[_exerciseIndex] : _fallbackQuests.first;
    final storyContext = current['storyContext'] as String? ?? 'Narrative Premise';
    final prompt = current['prompt'] as String? ?? 'What event logically follows next?';
    final rawOptions = current['options'] as List<dynamic>? ?? [];
    final options = rawOptions.cast<String>();
    final correctIndex = current['correctAnswerIndex'] as int? ?? 0;
    final explanation = current['explanation'] as String? ?? 'Events adhere to narrative prerequisite logic.';
    final sequenceLogic = current['sequenceLogic'] as String? ?? 'Chronological Progression';
    final hint = current['hint'] as String? ?? '';
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );
    final cyanInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.cyan400,
      const Color(0xFF0891B2),
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    final dark = ElitePhaseHelper.isDark(context);

    return PracticePhaseScaffold(
      title: 'Story Builder Practice',
      gameType: 'storyBuilder',
      level: widget.level,
      currentExerciseIndex: _exerciseIndex,
      totalExercises: _quests.length,
      isHintAvailable: hint.isNotEmpty && !_isAnswerChecked,
      onHint: hint.isNotEmpty && !_isAnswerChecked
          ? () => setState(() => _showHint = !_showHint)
          : null,
      onComplete: _markCompleteAndNavigate,
      child: PhaseScrollbar(
        controller: _scrollController,
        category: 'elite_mastery',
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Premise Card
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: ElitePhaseHelper.cardDecoration(
                  context,
                  borderAccent: AppColors.amber400,
                  radius: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 6.h,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amber400.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.psychology_rounded,
                                size: 13.sp,
                                color: amberInk,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                'PLOT ARCHITECT',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color: amberInk,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          constraints: BoxConstraints(maxWidth: 170.w),
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cyan400.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            sequenceLogic.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: cyanInk,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'OPENING PREMISE:',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.bold,
                        color: mutedInk,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '"$storyContext"',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: primaryInk,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 14.h),

              if (_showHint && !_isAnswerChecked)
                ElitePhaseHelper.buildHintBanner(context, hint),

              // Question Prompt
              Text(
                prompt,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: primaryInk,
                  height: 1.35,
                ),
              ),

              SizedBox(height: 12.h),

              // Options List
              for (int i = 0; i < options.length; i++) ...[
                Builder(
                  builder: (context) {
                    final isSelected = _selectedOptionIndex == i;
                    return Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: InkWell(
                        key: Key('practice_option_$i'),
                        onTap: () => _onSelectOption(i),
                        borderRadius: BorderRadius.circular(12.r),
                        child: Container(
                          padding: EdgeInsets.all(12.r),
                          decoration: ElitePhaseHelper.optionDecoration(
                            context,
                            isSelected: isSelected,
                            isChecked: _isAnswerChecked,
                            isCorrectOption: i == correctIndex,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 22.w,
                                height: 22.h,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.indigo500
                                      : (dark
                                            ? AppColors.slate800
                                            : AppColors.slate200),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  String.fromCharCode(65 + i),
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white
                                        : primaryInk,
                                  ),
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Text(
                                  options[i],
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    color: primaryInk,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],

              SizedBox(height: 12.h),

              // Check or Continue Button
              if (!_isAnswerChecked) ...[
                ElevatedButton(
                  key: const Key('practice_check_button'),
                  onPressed: _selectedOptionIndex != null ? _onCheckAnswer : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.indigo500,
                    disabledBackgroundColor: dark
                        ? AppColors.slate800
                        : AppColors.slate200,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    'EVALUATE SEQUENCE',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ] else ...[
                // Explanation Card
                Container(
                  key: const Key('practice_explanation_card'),
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: _isCorrect
                        ? AppColors.emerald500.withValues(alpha: 0.1)
                        : AppColors.rose500.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: _isCorrect ? emeraldInk : roseInk,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  _isCorrect ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                                  size: 16.sp,
                                  color: _isCorrect ? emeraldInk : roseInk,
                                ),
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    _isCorrect ? 'DISCOURSE VERIFIED' : 'NARRATIVE FRACTURE',
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.bold,
                                      color: _isCorrect ? emeraldInk : roseInk,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: const Key('practice_audio_button'),
                            icon: Icon(
                              Icons.volume_up_rounded,
                              size: 18.sp,
                              color: _isCorrect ? emeraldInk : roseInk,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => _playAudio(explanation),
                            tooltip: 'Listen to explanation',
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        explanation,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: primaryInk,
                          height: 1.45,
                        ),
                      ),
                      ElitePhaseHelper.buildTranslateBar(
                        context,
                        text: explanation,
                        accentColor: _isCorrect ? emeraldInk : roseInk,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 14.h),

                ElevatedButton(
                  key: const Key('practice_continue_button'),
                  onPressed: _onContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.indigo500,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    _exerciseIndex < _quests.length - 1 ? 'NEXT EXERCISE' : 'START MASTERY TEST',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }

  static const List<Map<String, dynamic>> _fallbackQuests = [
    {
      "id": "ELT_STORYBUILDER_L1_PRACTICE_Q1",
      "level": 1,
      "phase": "practice",
      "storyContext": "Priya filled the kettle at the sink.",
      "prompt": "What event must logically take place immediately after: \"Priya filled the kettle at the sink.\"?",
      "options": [
        "The water inside began to boil.",
        "The tea was warm enough to sip at the window.",
        "She tapped her card on the reader and took a seat.",
        "Stefan marked two spots on the wall where the shelf would hang."
      ],
      "correctAnswerIndex": 0,
      "correctAnswer": "The water inside began to boil.",
      "explanation":
          "Water cannot boil until the kettle has been filled and heated, and it cannot be poured until it is hot. Each step gives the next one something to work with.",
      "hint": "Ask which action has to happen before the water can boil.",
      "plotStructure": "Start, Process, Result, Enjoyment",
      "sequenceLogic": "Chronological Progression"
    }
  ];
}
