import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive Learn Phase screen for Idiom Match ("Metaphor & Etymology Vault").
///
/// Instructs learners on historical origins, figurative mental anchors,
/// and communicative registers for master-level idiomatic competence.
class IdiomMatchLearnScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;

  const IdiomMatchLearnScreen({
    super.key,
    required this.level,
    this.assetLoader,
  });

  @override
  State<IdiomMatchLearnScreen> createState() => _IdiomMatchLearnScreenState();
}

class _IdiomMatchLearnScreenState extends State<IdiomMatchLearnScreen> {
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
        gameType: 'idiomMatch',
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
      gameType: 'idiomMatch',
      level: widget.level,
      phase: 'learn',
    );
  }

  void _playAudio(String text) => ElitePhaseHelper.playAudio(text);

  @override
  Widget build(BuildContext context) {
    final current = _quests.isNotEmpty ? _quests[_currentIndex] : _fallbackQuests.first;
    final targetIdiom = current['targetIdiom'] as String? ?? 'under the weather';
    final meaning = current['meaning'] as String? ?? (current['explanation'] as String? ?? '');
    final idiomOrigin = current['idiomOrigin'] as String? ?? 'Historical colloquial metaphor.';
    final visualMetaphor = current['visualMetaphor'] as String? ?? 'Visual anchor.';
    final usageContext = current['usageContext'] as String? ?? 'Common workplace usage.';
    final exampleContext = current['exampleContext'] as String? ?? (current['question'] as String? ?? '');
    final authorInsight = current['authorInsight'] as String? ??
        'Idiomatic mastery means grasping the underlying metaphor — once visualized, the figurative meaning becomes second nature.';

    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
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
      title: 'Idiom Match',
      gameType: 'idiomMatch',
      level: widget.level,
      actionLabel: _currentIndex == _quests.length - 1 ? 'START IDIOM GYM' : 'NEXT IDIOM',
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
              // Header Badge Card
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
                                Icons.format_quote_rounded,
                                size: 13.sp,
                                color: amberInk,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                'ETYMOLOGY & METAPHOR VAULT',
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
                            usageContext.toUpperCase(),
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
                          child: Text(
                            '"$targetIdiom"',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: primaryInk,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('learn_audio_button'),
                          icon: Icon(
                            Icons.volume_up_rounded,
                            size: 20.sp,
                            color: amberInk,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => _playAudio(targetIdiom),
                          tooltip: 'Listen to idiom',
                        ),
                      ],
                    ),
                    ElitePhaseHelper.buildTranslateBar(
                      context,
                      text: '$targetIdiom — $meaning',
                      accentColor: amberInk,
                    ),
                  ],
                ),
              ),

              SizedBox(height: 14.h),

              // Meaning & Definition Card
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
                            'MEANING & CONVERSATIONAL NUANCE',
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
                      meaning,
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

              // Etymology Origin Card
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
                          Icons.history_edu_rounded,
                          size: 15.sp,
                          color: cyanInk,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'HISTORICAL ETYMOLOGY',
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
                      idiomOrigin,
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

              // Visual Metaphor Anchor Card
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
                          Icons.remove_red_eye_outlined,
                          size: 15.sp,
                          color: emeraldInk,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'VISUAL METAPHOR ANCHOR',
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
                      visualMetaphor,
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

              SizedBox(height: 14.h),

              // Authentic Context in Action Card
              if (exampleContext.isNotEmpty) ...[
                Container(
                  padding: EdgeInsets.all(14.r),
                  decoration: ElitePhaseHelper.cardDecoration(context),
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
                                  Icons.chat_bubble_outline_rounded,
                                  size: 14.sp,
                                  color: mutedInk,
                                ),
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    'AUTHENTIC SCENARIO IN ACTION',
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.bold,
                                      color: mutedInk,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.volume_up_rounded,
                              size: 18.sp,
                              color: mutedInk,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => _playAudio(exampleContext),
                            tooltip: 'Listen to context',
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        exampleContext,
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
              ],

              // Author Insight Card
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
                  _currentIndex < _quests.length - 1 ? 'NEXT IDIOM' : 'START IDIOM GYM',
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
      "id": "ELT_IDIOMMATCH_L1_LEARN_Q1",
      "level": 1,
      "phase": "learn",
      "targetIdiom": "under the weather",
      "optimalResponse": "under the weather",
      "meaning":
          "'Under the weather' means slightly ill or not quite yourself. It is a mild, polite way to explain a sick day without giving details.",
      "idiomOrigin":
          "A popular theory links it to sailors sent below deck in bad weather to rest and recover; the phrase has been in colloquial use for centuries.",
      "visualMetaphor":
          "Picture a small grey rain cloud parked over someone's head as they sneeze into a tissue.",
      "usageContext":
          "Casual and polite; handy for calling in sick or explaining why you're quiet today.",
      "exampleContext":
          "Marco texted his manager: 'I can't come in today. I've been sneezing all morning and I feel awful.'",
      "instruction": "Study the metaphor, historical etymology, and authentic usage of this idiom.",
      "explanation":
          "'Under the weather' means slightly ill or not quite yourself. It is a mild, polite way to explain a sick day without giving details.",
      "hint": "Think of a storm cloud sitting right over your head.",
      "authorInsight":
          "Idiomatic mastery means grasping the underlying metaphor — once visualized, the figurative meaning becomes second nature."
    }
  ];
}
