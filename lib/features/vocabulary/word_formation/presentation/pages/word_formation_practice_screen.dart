import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/word_formation/data/services/word_formation_curriculum_service.dart';
import 'package:vowl/features/vocabulary/word_formation/data/services/word_formation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/word_formation/presentation/widgets/word_formation_family_tree.dart';
import 'package:vowl/features/vocabulary/word_formation/presentation/widgets/word_formation_morph_core.dart';
import 'package:vowl/features/vocabulary/word_formation/presentation/widgets/word_formation_morph_launcher.dart';
import 'package:vowl/features/vocabulary/word_formation/presentation/widgets/word_formation_sentence_slot.dart';

/// Practice Phase screen for Word Formation: The Directional Morph Launcher.
class WordFormationPracticeScreen extends StatefulWidget {
  final int level;

  const WordFormationPracticeScreen({super.key, required this.level});

  @override
  State<WordFormationPracticeScreen> createState() =>
      _WordFormationPracticeScreenState();
}

class _WordFormationPracticeScreenState
    extends State<WordFormationPracticeScreen> {
  final ScrollController _scrollController = ScrollController();
  List<PhasedQuest> _quests = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  String? _selectedDirection;
  bool _isAnswered = false;
  bool? _isCorrect;
  int _shakeCount = 0;
  int _comboStreak = 0;
  final Set<String> _dueReviewRoots = <String>{};
  String? _translatedInsight;
  String? _insightLanguageCode;
  bool _showTranslatedInsight = false;

  @override
  void initState() {
    super.initState();
    _loadQuests();
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(locale: 'en-US'));
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    TtsSpeakerButtonWidget.stopAll();
    super.dispose();
  }

  Future<void> _loadQuests() async {
    final quests = await WordFormationCurriculumService().getPracticeQuests(
      widget.level,
    );
    if (mounted) {
      setState(() {
        _quests = quests;
        _isLoading = false;
      });
      for (final q in quests) {
        final r = (q.rawExtra['rootWord'] as String?) ?? q.word ?? '';
        if (r.isNotEmpty) {
          WordFormationMistakeVault().isReviewDue(r).then((due) {
            if (due && mounted) setState(() => _dueReviewRoots.add(r));
          });
        }
      }
    }
  }

  void _onDirectionSelected(String direction) {
    if (_isAnswered && _isCorrect == true) return;

    final quest = _quests[_currentIndex];
    final extra = quest.rawExtra;
    final correctDir = (extra['correctDirection'] as String? ?? 'north')
        .trim()
        .toLowerCase();
    final isMatch = direction.trim().toLowerCase() == correctDir;
    final root = (extra['rootWord'] as String?) ?? quest.word ?? '';

    if (isMatch) {
      _comboStreak++;
      _dueReviewRoots.remove(root);
      WordFormationMistakeVault().recordSuccess(root);
      di.sl<HapticService>().success();
      di.sl<SoundService>().playCorrect();
      setState(() {
        _selectedDirection = direction;
        _isAnswered = true;
        _isCorrect = true;
      });
      final sentence = extra['sentence'] as String? ?? quest.example ?? '';
      final target =
          extra['targetWord'] as String? ?? quest.correctAnswer ?? '';
      if (sentence.isNotEmpty && target.isNotEmpty) {
        final fullText = sentence.replaceAll('_______', target);
        di.sl<TtsService>().speak(fullText);
      }
    } else {
      _comboStreak = 0;
      WordFormationMistakeVault().recordMistake(root);
      di.sl<HapticService>().error();
      di.sl<SoundService>().playWrong();
      setState(() {
        _selectedDirection = direction;
        _isAnswered = false; // Keep pads interactive so learner can retry!
        _isCorrect = false;
        _shakeCount++;
      });
    }
  }

  void _onNext() {
    TtsSpeakerButtonWidget.stopAll();
    if (_currentIndex < _quests.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedDirection = null;
        _isAnswered = false;
        _isCorrect = null;
        _translatedInsight = null;
        _insightLanguageCode = null;
        _showTranslatedInsight = false;
      });
      VocabularyScrollbar.resetOffset(context, _scrollController);
    } else {
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'wordFormation',
        level: widget.level,
        phase: 'practice',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);
    final primaryColor = theme.primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return PracticePhaseScaffold(
        title: 'Practice: Word Forms',
        gameType: 'wordFormation',
        level: widget.level,
        currentExerciseIndex: 0,
        totalExercises: 3,
        isLoading: true,
        isActionEnabled: false,
        onComplete: _onNext,
        child: VocabularyPhaseShimmer(primaryColor: primaryColor),
      );
    }

    final quest = _quests[_currentIndex];
    final extra = quest.rawExtra;
    final rootWord = (extra['rootWord'] as String?) ?? quest.word ?? 'ROOT';
    final rootMeaning = (extra['rootMeaning'] as String?) ?? quest.definition;
    final sentence =
        (extra['sentence'] as String?) ??
        quest.example ??
        'Sentence with _______';
    final targetWord =
        (extra['targetWord'] as String?) ?? quest.correctAnswer ?? 'TARGET';
    final targetRole = (extra['targetRole'] as String?) ?? 'Target';
    final roleClue = extra['roleClue'] as String?;
    final correctDir = extra['correctDirection'] as String? ?? 'north';
    final bounceFeedback = extra['bounceFeedback'] as String?;
    final explanation = extra['explanation'] as String?;
    final familyTree = (extra['familyTree'] is List)
        ? (extra['familyTree'] as List).map((e) => e.toString()).toList()
        : <String>[];

    final northWord = (extra['northNoun'] as String?) ?? '${rootWord}_NOUN';
    final eastWord = (extra['eastAdjective'] as String?) ?? '${rootWord}_ADJ';
    final southWord = (extra['southAdverb'] as String?) ?? '${rootWord}_ADV';
    final westWord = (extra['westOpposite'] as String?) ?? '${rootWord}_OPP';

    return PracticePhaseScaffold(
      title: 'Practice: $rootWord',
      gameType: 'wordFormation',
      level: widget.level,
      currentExerciseIndex: _currentIndex,
      totalExercises: _quests.length,
      onComplete: _onNext,
      isActionEnabled: _isAnswered && _isCorrect == true,
      actionLabel: _currentIndex < _quests.length - 1
          ? 'Next Exercise'
          : 'Start Mastery Challenge',
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Column(
          children: [
            Expanded(
              child: VocabularyScrollbar(
                controller: _scrollController,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                  children: [
                    SizedBox(height: 12.h),
                    WordFormationSentenceSlot(
                      sentence: sentence,
                      formedWord: _isAnswered && _isCorrect == true
                          ? targetWord
                          : null,
                      rootWord: rootWord,
                      targetRole: targetRole,
                      roleClue: _dueReviewRoots.contains(rootWord)
                          ? 'Spaced Review: Focus on the root word!'
                          : roleClue,
                      isAnswered: _isAnswered,
                      isCorrect: _isCorrect,
                      primaryColor: primaryColor,
                      bounceFeedback: bounceFeedback,
                      shakeCount: _shakeCount,
                    ),
                    SizedBox(height: 12.h),
                    WordFormationMorphCore(
                      rootWord: rootWord,
                      rootMeaning: rootMeaning,
                      primaryColor: primaryColor,
                      isDark: isDark,
                    ),
                    SizedBox(height: 12.h),
                    WordFormationMorphLauncher(
                      northWord: northWord,
                      eastWord: eastWord,
                      southWord: southWord,
                      westWord: westWord,
                      selectedDirection: _selectedDirection,
                      correctDirection: (_isAnswered || _isCorrect == false)
                          ? correctDir
                          : null,
                      isAnswered: _isAnswered,
                      primaryColor: primaryColor,
                      comboStreak: _comboStreak,
                      onDirectionSelected: _onDirectionSelected,
                    ),
                    if (_isAnswered &&
                        _isCorrect == true &&
                        familyTree.isNotEmpty) ...[
                      SizedBox(height: 12.h),
                      WordFormationFamilyTree(
                        familyTree: familyTree,
                        color: primaryColor,
                      ),
                    ],
                    if (_isAnswered &&
                        _isCorrect == true &&
                        explanation != null &&
                        explanation.isNotEmpty) ...[
                      SizedBox(height: 12.h),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gameCorrect.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: AppColors.gameCorrect.withValues(
                              alpha: 0.25,
                            ),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lightbulb_rounded,
                              color: AppColors.gameCorrect,
                              size: 18.r,
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Grammar Insight',
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.gameCorrect,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (_translatedInsight != null) ...[
                                        GestureDetector(
                                          onTap: () => setState(
                                            () => _showTranslatedInsight =
                                                !_showTranslatedInsight,
                                          ),
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6.w,
                                              vertical: 2.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.gameCorrect
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(6.r),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.undo_rounded,
                                                  size: 10.r,
                                                  color: AppColors.gameCorrect,
                                                ),
                                                SizedBox(width: 3.w),
                                                Text(
                                                  _showTranslatedInsight
                                                      ? 'Original (EN)'
                                                      : 'Translated',
                                                  style: TextStyle(
                                                    fontFamily: 'Outfit',
                                                    fontSize: 10.sp,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.gameCorrect,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 4.w),
                                      ],
                                      TranslateButtonWidget(
                                        originalText: explanation,
                                        onTranslationComplete: (t) =>
                                            setState(() {
                                              _translatedInsight = t;
                                              _showTranslatedInsight = true;
                                            }),
                                        onTranslationWithLanguage: (t, code) =>
                                            setState(() {
                                              _translatedInsight = t;
                                              _insightLanguageCode = code;
                                              _showTranslatedInsight = true;
                                            }),
                                        iconSize: 13.r,
                                        iconColor: AppColors.gameCorrect,
                                        padding: EdgeInsets.all(2.r),
                                      ),
                                      if (_showTranslatedInsight &&
                                          _translatedInsight != null &&
                                          _insightLanguageCode != null &&
                                          _insightLanguageCode!.isNotEmpty) ...[
                                        SizedBox(width: 4.w),
                                        TtsSpeakerButtonWidget(
                                          text: _translatedInsight!,
                                          locale: _insightLanguageCode,
                                          color: AppColors.gameCorrect,
                                          size: 13.r,
                                        ),
                                      ],
                                    ],
                                  ),
                                  SizedBox(height: 4.h),
                                  GestureDetector(
                                    onTap: _translatedInsight != null
                                        ? () => setState(
                                            () => _showTranslatedInsight =
                                                !_showTranslatedInsight,
                                          )
                                        : null,
                                    child: Text(
                                      _showTranslatedInsight &&
                                              _translatedInsight != null
                                          ? _translatedInsight!
                                          : explanation,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 13.sp,
                                        fontStyle: _showTranslatedInsight
                                            ? FontStyle.italic
                                            : FontStyle.normal,
                                        fontWeight: FontWeight.w400,
                                        color: isDark
                                            ? Colors.white70
                                            : Colors.black87,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: 16.h),
                  ],
                ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
