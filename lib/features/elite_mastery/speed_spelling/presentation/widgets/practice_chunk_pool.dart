import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_practice_controller.dart';

/// Grapheme chunk pool, beat-specific coaching banner, and post-check
/// explanation card for the Practice phase.
class PracticeChunkPool extends StatelessWidget {
  final SpeedSpellingPracticeItem item;
  final List<int?> placedPoolIndices;
  final bool isVerifiedCorrect;
  final String? coachingNote;
  final ValueChanged<int> onTapChunk;
  final VoidCallback? onPlaySentence;

  const PracticeChunkPool({
    super.key,
    required this.item,
    required this.placedPoolIndices,
    required this.isVerifiedCorrect,
    required this.coachingNote,
    required this.onTapChunk,
    this.onPlaySentence,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final categoryInk = ElitePhaseHelper.accentInk(
      context,
      CategoryColors.accessibleAccent(
        CategoryColors.eliteMastery,
        isDark: true,
      ),
      CategoryColors.eliteMasteryDark,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );

    if (isVerifiedCorrect) {
      return Container(
        key: const Key('practice_explanation_card'),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: AppColors.emerald500.withValues(alpha: dark ? 0.14 : 0.1),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: emeraldInk, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18.sp,
                  color: emeraldInk,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    item.ipa.isNotEmpty
                        ? '${item.word} (${item.ipa})'
                        : item.word,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: emeraldInk,
                    ),
                  ),
                ),
              ],
            ),
            if (item.explanation.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text(
                item.explanation,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.5.sp,
                  color: primaryInk,
                  height: 1.45,
                ),
              ),
            ],
            if (item.confusableTrap.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: CategoryColors.eliteMastery.withValues(
                    alpha: dark ? 0.14 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  'Often mixed up: ${item.confusableTrap}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: categoryInk,
                  ),
                ),
              ),
            ],
            if (item.realLifeTip.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text(
                "Where you'll use it: ${item.realLifeTip}",
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: secondaryInk,
                ),
              ),
            ],
            SizedBox(height: 8.h),
            EliteTranslateBar(
              buttonKey: const Key('practice_explanation_translate_button'),
              toggleKey: const Key('practice_explanation_translate_toggle'),
              originalText: item.realLifeTip.isNotEmpty
                  ? '${item.explanation}\n${item.realLifeTip}'
                  : (item.explanation.isNotEmpty
                        ? item.explanation
                        : item.word),
              accentColor: emeraldInk,
              minTouchTarget: 48,
              stopAudioOnToggle: true,
            ),
            if (onPlaySentence != null) ...[
              SizedBox(height: 8.h),
              Align(
                alignment: Alignment.centerRight,
                child: ScaleButton(
                  key: const Key('practice_hear_sentence_button'),
                  onTap: onPlaySentence,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: emeraldInk.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.campaign_rounded,
                          size: 16.sp,
                          color: emeraldInk,
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          'Hear Sentence',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: emeraldInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final usedSet = placedPoolIndices.whereType<int>().toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (coachingNote != null && coachingNote!.trim().isNotEmpty) ...[
          Container(
            key: const Key('practice_coaching_banner'),
            margin: EdgeInsets.only(bottom: 12.h),
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: CategoryColors.eliteMastery.withValues(
                alpha: dark ? 0.14 : 0.14,
              ),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: CategoryColors.eliteMastery.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.auto_fix_high_rounded,
                      size: 17.sp,
                      color: categoryInk,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        coachingNote!,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: primaryInk,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                EliteTranslateBar(
                  buttonKey: const Key('practice_coaching_translate_button'),
                  originalText: coachingNote!,
                  accentColor: categoryInk,
                  label: 'Translate coaching',
                  minTouchTarget: 48,
                  stopAudioOnToggle: true,
                ),
              ],
            ),
          ),
        ],
        Container(
          key: const Key('practice_chunk_pool'),
          padding: EdgeInsets.all(14.r),
          decoration: ElitePhaseHelper.cardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tap pieces below to fill the word:',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: ElitePhaseHelper.mutedInk(context),
                ),
              ),
              SizedBox(height: 12.h),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10.w,
                runSpacing: 10.h,
                children: List.generate(item.chunkPool.length, (i) {
                  final chunk = item.chunkPool[i];
                  final isUsed = usedSet.contains(i);

                  return Semantics(
                    button: !isUsed,
                    enabled: !isUsed,
                    label: 'Sound piece $chunk',
                    child: Opacity(
                      opacity: isUsed ? 0.32 : 1.0,
                      child: ScaleButton(
                        key: Key('practice_chunk_tile_$i'),
                        onTap: isUsed ? null : () => onTapChunk(i),
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 56,
                            minHeight: 48,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: isUsed
                                ? (dark
                                      ? AppColors.slate800
                                      : AppColors.slate100)
                                : (dark ? AppColors.slate800 : Colors.white),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: isUsed
                                  ? (dark
                                        ? AppColors.slate700
                                        : AppColors.slate200)
                                  : CategoryColors.eliteMastery.withValues(
                                      alpha: 0.65,
                                    ),
                              width: 1.4,
                            ),
                          ),
                          child: Text(
                            chunk,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w700,
                              color: primaryInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
