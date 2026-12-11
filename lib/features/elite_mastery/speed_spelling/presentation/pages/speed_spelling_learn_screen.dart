import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive Learn Phase screen for Speed Spelling ("Orthography & Morphology Vault").
///
/// Instructs learners on phoneme-grapheme correspondences, morphemic roots,
/// etymological patterns, and silent letter conventions for rapid orthographic decoding.
class SpeedSpellingLearnScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;

  const SpeedSpellingLearnScreen({
    super.key,
    required this.level,
    this.assetLoader,
  });

  @override
  State<SpeedSpellingLearnScreen> createState() =>
      _SpeedSpellingLearnScreenState();
}

class _SpeedSpellingLearnScreenState extends State<SpeedSpellingLearnScreen> {
  final ScrollController _scrollController = ScrollController();
  int _currentIndex = 0;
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
        phase: 'learn',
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

  void _onNext() {
    ElitePhaseHelper.playStepFeedback();

    if (_currentIndex < _quests.length - 1) {
      setState(() {
        _currentIndex++;
      });
      ElitePhaseHelper.resetScroll(context, _scrollController);
    } else {
      _markCompleteAndNavigate();
    }
  }

  void _markCompleteAndNavigate() {
    ElitePhaseHelper.completePhase(
      context,
      gameType: 'speedSpelling',
      level: widget.level,
      phase: 'learn',
    );
  }

  void _playAudio(String text) => ElitePhaseHelper.playAudio(text);

  @override
  Widget build(BuildContext context) {
    final current =
        _quests.isNotEmpty ? _quests[_currentIndex] : _fallbackQuests.first;

    final targetWord = current['targetWord'] as String? ??
        current['word'] as String? ??
        'Target Word';
    final spellingRule = current['spellingRule'] as String? ?? 'Pattern: Orthography';
    final difficultyTier = current['difficultyTier'] as String? ?? 'Common';
    final syllableBreakdown = current['syllableBreakdown'] as String? ?? targetWord;
    final instruction = current['instruction'] as String? ??
        'Master the phoneme-grapheme correspondences, morphology, and orthographic patterns.';
    final explanation = current['explanation'] as String? ?? '';
    final hint = current['hint'] as String? ?? '';
    final orthographyTip = current['orthographyTip'] as String? ??
        'Analyze the root morpheme and etymological spelling pattern: $spellingRule.';
    final authorInsight = current['authorInsight'] as String? ??
        'Orthographic mastery requires understanding morphemic roots and historical phonology rather than relying solely on acoustic memory.';

    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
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

    return LearnPhaseScaffold(
      title: 'Speed Spelling',
      gameType: 'speedSpelling',
      level: widget.level,
      actionLabel: _currentIndex < _quests.length - 1 ? 'NEXT WORD' : 'START SPELLING SPRINT',
      onComplete: _onNext,
      onPrevious: _currentIndex > 0
          ? () {
              ElitePhaseHelper.stopAudio();
              setState(() => _currentIndex--);
              ElitePhaseHelper.resetScroll(context, _scrollController);
            }
          : null,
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
              // Progress Indicator Badge
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8.w,
                runSpacing: 6.h,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: AppColors.indigo500.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'ORTHOGRAPHY VAULT: ${_currentIndex + 1} OF ${_quests.length}',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.bold,
                        color: indigoInk,
                        letterSpacing: 0.5,
                      ),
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

              SizedBox(height: 16.h),

              // Target Word & Syllable Hero Card
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: ElitePhaseHelper.heroCardDecoration(
                  context,
                  accentColor: AppColors.indigo500,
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
                                Icons.spellcheck_rounded,
                                size: 13.sp,
                                color: amberInk,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                'ORTHOGRAPHY PATTERN',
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
                          constraints: BoxConstraints(maxWidth: 180.w),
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
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                instruction,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                  color: mutedInk,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                targetWord,
                                style: TextStyle(
                                  fontSize: 24.sp,
                                  fontWeight: FontWeight.bold,
                                  color: primaryInk,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                syllableBreakdown,
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w500,
                                  color: cyanInk,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('learn_audio_button'),
                          icon: Icon(
                            Icons.volume_up_rounded,
                            size: 22.sp,
                            color: amberInk,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => _playAudio(targetWord),
                          tooltip: 'Listen to word pronunciation',
                        ),
                      ],
                    ),
                    ElitePhaseHelper.buildTranslateBar(
                      context,
                      text: targetWord,
                      accentColor: indigoInk,
                    ),
                  ],
                ),
              ),

              SizedBox(height: 14.h),

              // Phoneme-Grapheme & Explanation Card
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: ElitePhaseHelper.cardDecoration(
                  context,
                  borderAccent: AppColors.indigo400,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 15.sp,
                          color: indigoInk,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'PHONEME-GRAPHEME ANALYSIS',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.bold,
                              color: indigoInk,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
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
                  ],
                ),
              ),

              SizedBox(height: 14.h),

              // Orthography Tip & Rule Card
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: ElitePhaseHelper.cardDecoration(
                  context,
                  borderAccent: AppColors.cyan400,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.rule_rounded,
                          size: 15.sp,
                          color: cyanInk,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'ORTHOGRAPHY DECODING TIP',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.bold,
                              color: cyanInk,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      orthographyTip,
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: primaryInk,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),

              if (hint.isNotEmpty) ...[
                SizedBox(height: 14.h),
                // Memory Anchor & Hint Card
                Container(
                  padding: EdgeInsets.all(14.r),
                  decoration: ElitePhaseHelper.cardDecoration(
                    context,
                    borderAccent: AppColors.emerald500,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.psychology_alt_rounded,
                            size: 15.sp,
                            color: emeraldInk,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              'AUDITORY & MNEMONIC ANCHOR',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold,
                                color: emeraldInk,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        hint,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: primaryInk,
                          height: 1.45,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              SizedBox(height: 14.h),

              // Mental Model Insight Card
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: ElitePhaseHelper.cardDecoration(
                  context,
                  borderAccent: AppColors.amber400,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.psychology_rounded,
                      size: 18.sp,
                      color: amberInk,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MENTAL MODEL INSIGHT',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.bold,
                              color: amberInk,
                              letterSpacing: 0.5,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            authorInsight,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: secondaryInk,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // Advance Button
              ElevatedButton(
                key: const Key('learn_continue_button'),
                onPressed: _onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.indigo500,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _currentIndex < _quests.length - 1 ? 'NEXT WORD' : 'START SPELLING SPRINT',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }

  static const List<Map<String, dynamic>> _fallbackQuests = [
    {
      'id': 'ELT_SPEEDSPELLING_L1_LEARN_Q1',
      'targetWord': 'pen',
      'word': 'pen',
      'spellingRule': 'Pattern: Short Vowel',
      'difficultyTier': 'Common',
      'syllableBreakdown': 'pen',
      'instruction': 'Master the phoneme-grapheme correspondences, morphology, and orthographic patterns.',
      'explanation': 'In three-letter words, the short /e/ sound is spelled with the letter e: pen, net, red. The vowel sits between two consonants.',
      'hint': 'The vowel sounds like the one in \'bed\'. Three letters in all.',
      'orthographyTip': 'Analyze the root morpheme and etymological spelling pattern: Pattern: Short Vowel.',
      'authorInsight': 'Orthographic mastery requires understanding morphemic roots and historical phonology rather than relying solely on acoustic memory.'
    },
    {
      'id': 'ELT_SPEEDSPELLING_L1_LEARN_Q2',
      'targetWord': 'bus',
      'word': 'bus',
      'spellingRule': 'Pattern: Short Vowel',
      'difficultyTier': 'Common',
      'syllableBreakdown': 'bus',
      'instruction': 'Master the phoneme-grapheme correspondences, morphology, and orthographic patterns.',
      'explanation': 'Short /ʌ/ in a small word is spelled u: bus, cup, sun. The closing /s/ is written with a plain s, not z or c.',
      'hint': 'Its vowel matches \'cup\' and \'sun\'; the final sound is /s/.',
      'orthographyTip': 'Analyze the root morpheme and etymological spelling pattern: Pattern: Short Vowel.',
      'authorInsight': 'Orthographic mastery requires understanding morphemic roots and historical phonology rather than relying solely on acoustic memory.'
    },
    {
      'id': 'ELT_SPEEDSPELLING_L1_LEARN_Q3',
      'targetWord': 'job',
      'word': 'job',
      'spellingRule': 'Pattern: Short Vowel',
      'difficultyTier': 'Common',
      'syllableBreakdown': 'job',
      'instruction': 'Master the phoneme-grapheme correspondences, morphology, and orthographic patterns.',
      'explanation': 'Short /o/ is spelled o in words like job, hot and top. Some accents say it closer to /ɑ/, which can tempt you toward \'a\', but the spelling stays o.',
      'hint': 'Short /o/ as in \'hot\' and \'top\'. The middle letter isn\'t an a.',
      'orthographyTip': 'Analyze the root morpheme and etymological spelling pattern: Pattern: Short Vowel.',
      'authorInsight': 'Orthographic mastery requires understanding morphemic roots and historical phonology rather than relying solely on acoustic memory.'
    },
  ];
}
