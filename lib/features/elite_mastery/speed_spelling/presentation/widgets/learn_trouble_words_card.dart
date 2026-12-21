import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_stats_store.dart';

/// Zero-cost spaced mistake review pill shown at the top of Learn whenever
/// the learner has previously missed words in Mastery.
class LearnTroubleWordsCard extends StatefulWidget {
  final List<SpeedSpellingTroubleWord> troubleWords;
  final ValueChanged<String> onSpeakWord;

  const LearnTroubleWordsCard({
    super.key,
    required this.troubleWords,
    required this.onSpeakWord,
  });

  @override
  State<LearnTroubleWordsCard> createState() => _LearnTroubleWordsCardState();
}

class _LearnTroubleWordsCardState extends State<LearnTroubleWordsCard> {
  final ValueNotifier<bool> _expanded = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _expanded.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.troubleWords.isEmpty) return const SizedBox.shrink();

    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final categoryInk = ElitePhaseHelper.accentInk(
      context,
      CategoryColors.accessibleAccent(
        CategoryColors.eliteMastery,
        isDark: true,
      ),
      CategoryColors.eliteMasteryDark,
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _expanded,
      builder: (context, isOpen, _) {
        return Container(
          key: const Key('learn_trouble_words_card'),
          margin: EdgeInsets.only(bottom: 12.h),
          padding: EdgeInsets.all(12.r),
          decoration: ElitePhaseHelper.cardDecoration(
            context,
            borderAccent: CategoryColors.eliteMastery,
            borderWidth: 1.2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScaleButton(
                key: const Key('learn_trouble_words_toggle'),
                onTap: () => _expanded.value = !isOpen,
                child: Row(
                  children: [
                    Icon(
                      Icons.history_edu_rounded,
                      size: 18.sp,
                      color: categoryInk,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'Review ${widget.troubleWords.length} Past Tricky ${widget.troubleWords.length == 1 ? 'Word' : 'Words'}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: primaryInk,
                        ),
                      ),
                    ),
                    Icon(
                      isOpen
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20.sp,
                      color: mutedInk,
                    ),
                  ],
                ),
              ),
              if (isOpen) ...[
                SizedBox(height: 10.h),
                for (final entry in widget.troubleWords.take(5))
                  Padding(
                    padding: EdgeInsets.only(bottom: 6.h),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: CategoryColors.eliteMastery.withValues(
                          alpha: 0.09,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.ipa.isNotEmpty
                                      ? '${entry.word} · ${entry.ipa}'
                                      : entry.word,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w700,
                                    color: primaryInk,
                                  ),
                                ),
                                if (entry.rule.isNotEmpty) ...[
                                  SizedBox(height: 2.h),
                                  Text(
                                    entry.rule,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.5.sp,
                                      color: mutedInk,
                                    ),
                                  ),
                                  EliteTranslateBar(
                                    originalText: entry.rule,
                                    accentColor: categoryInk,
                                    label: 'Translate rule',
                                    minTouchTarget: 48,
                                    stopAudioOnToggle: true,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          ScaleButton(
                            onTap: () => widget.onSpeakWord(entry.word),
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.volume_up_rounded,
                                size: 18.sp,
                                color: categoryInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
