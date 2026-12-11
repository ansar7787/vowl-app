import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive Practice Phase screen for Speed Spelling ("Spelling Sprint Gym").
///
/// Challenges learners to discriminate between valid orthographic forms and
/// deceptive phonetic/silent-letter distractors before entering the timed Mastery typing gauntlet.
class SpeedSpellingPracticeScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;

  const SpeedSpellingPracticeScreen({
    super.key,
    required this.level,
    this.assetLoader,
  });

  @override
  State<SpeedSpellingPracticeScreen> createState() =>
      _SpeedSpellingPracticeScreenState();
}

class _SpeedSpellingPracticeScreenState
    extends State<SpeedSpellingPracticeScreen> {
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
        gameType: 'speedSpelling',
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
      _completePracticeAndNavigate();
    }
  }

  void _completePracticeAndNavigate() {
    ElitePhaseHelper.completePhase(
      context,
      gameType: 'speedSpelling',
      level: widget.level,
      phase: 'practice',
    );
  }

  void _playAudio(String text) => ElitePhaseHelper.playAudio(text);

  @override
  Widget build(BuildContext context) {
    final current =
        _quests.isNotEmpty ? _quests[_exerciseIndex] : _fallbackQuests.first;

    final word = current['word'] as String? ?? 'word';
    final spellingRule =
        current['spellingRule'] as String? ?? 'Pattern: Orthography';
    final difficultyTier = current['difficultyTier'] as String? ?? 'Common';
    final instruction = current['instruction'] as String? ??
        'Identify the correct spelling while avoiding phonetic traps and silent letter errors.';
    final prompt = current['prompt'] as String? ??
        'Select the correctly spelled word (${word.length} letters):';
    final options = (current['options'] as List<dynamic>? ?? [word])
        .cast<String>();
    final correctIndex = current['correctAnswerIndex'] as int? ?? 0;
    final explanation = current['explanation'] as String? ?? '';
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
      title: 'Speed Spelling Practice',
      gameType: 'speedSpelling',
      level: widget.level,
      currentExerciseIndex: _exerciseIndex,
      totalExercises: _quests.length,
      isHintAvailable: hint.isNotEmpty && !_isAnswerChecked,
      onHint: hint.isNotEmpty && !_isAnswerChecked
          ? () => setState(() => _showHint = !_showHint)
          : null,
      onComplete: _completePracticeAndNavigate,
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
              // Exercise Header Card
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: ElitePhaseHelper.cardDecoration(
                  context,
                  borderAccent: AppColors.indigo500,
                  borderAlpha: 0.35,
                  borderWidth: 1.5,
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
                                Icons.bolt_rounded,
                                size: 13.sp,
                                color: amberInk,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                'ORTHOGRAPHY SPRINT',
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
                            spellingRule.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: cyanInk,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.emerald500.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            difficultyTier.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: emeraldInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      instruction,
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: mutedInk,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            prompt,
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: primaryInk,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('practice_audio_button'),
                          icon: Icon(
                            Icons.volume_up_rounded,
                            size: 20.sp,
                            color: amberInk,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => _playAudio(word),
                          tooltip: 'Pronounce word',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 14.h),

              if (_showHint && !_isAnswerChecked)
                ElitePhaseHelper.buildHintBanner(context, hint),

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
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 12.h,
                          ),
                          decoration: ElitePhaseHelper.optionDecoration(
                            context,
                            isSelected: isSelected,
                            isChecked: _isAnswerChecked,
                            isCorrectOption: i == correctIndex,
                          ),
                          child: Row(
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
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Text(
                                  options[i],
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    color: primaryInk,
                                    letterSpacing: 0.8,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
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
                  onPressed:
                      _selectedOptionIndex != null ? _onCheckAnswer : null,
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
                    'CHECK SPELLING',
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
                                  _isCorrect
                                      ? Icons.check_circle_rounded
                                      : Icons.info_outline_rounded,
                                  size: 16.sp,
                                  color: _isCorrect ? emeraldInk : roseInk,
                                ),
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    _isCorrect
                                        ? 'ORTHOGRAPHY VERIFIED'
                                        : 'PHONETIC TRAP DETECTED',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.bold,
                                      color: _isCorrect ? emeraldInk : roseInk,
                                      letterSpacing: 0.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        explanation,
                        style: TextStyle(
                          fontSize: 12.sp,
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
                    _exerciseIndex < _quests.length - 1
                        ? 'NEXT EXERCISE'
                        : 'START MASTERY SPRINT',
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
      'id': 'ELT_SPEEDSPELLING_L1_PRACTICE_Q1',
      'word': 'pen',
      'prompt': 'Select the correctly spelled word (3 letters):',
      'options': ['pen', 'pan', 'penn', 'pin'],
      'correctAnswerIndex': 0,
      'correctAnswer': 'pen',
      'spellingRule': 'Pattern: Short Vowel',
      'difficultyTier': 'Common',
      'instruction': 'Identify the correct spelling while avoiding phonetic traps and silent letter errors.',
      'explanation': 'In three-letter words, the short /e/ sound is spelled with the letter e: pen, net, red. The correct form is "pen".',
    },
    {
      'id': 'ELT_SPEEDSPELLING_L1_PRACTICE_Q2',
      'word': 'bus',
      'prompt': 'Select the correctly spelled word (3 letters):',
      'options': ['bos', 'buss', 'bus', 'buse'],
      'correctAnswerIndex': 2,
      'correctAnswer': 'bus',
      'spellingRule': 'Pattern: Short Vowel',
      'difficultyTier': 'Common',
      'instruction': 'Identify the correct spelling while avoiding phonetic traps and silent letter errors.',
      'explanation': 'Short /ʌ/ in a small word is spelled u: bus, cup, sun. The closing /s/ is written with a plain s, not z or c. The correct form is "bus".',
    },
    {
      'id': 'ELT_SPEEDSPELLING_L1_PRACTICE_Q3',
      'word': 'job',
      'prompt': 'Select the correctly spelled word (3 letters):',
      'options': ['job', 'jop', 'jod', 'jub'],
      'correctAnswerIndex': 0,
      'correctAnswer': 'job',
      'spellingRule': 'Pattern: Short Vowel',
      'difficultyTier': 'Common',
      'instruction': 'Identify the correct spelling while avoiding phonetic traps and silent letter errors.',
      'explanation': 'Short /o/ is spelled o in words like job, hot and top. The correct form is "job".',
    },
  ];
}
