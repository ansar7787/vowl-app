import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_learn_controller.dart';

/// Common misspelling trap contrast and real-world sentence cards
/// for the Speed Spelling Learn phase.
class LearnTrapContextCards extends StatelessWidget {
  final SpeedSpellingLearnItem item;
  final VoidCallback onPlayContext;
  final ValueChanged<String>? onSpeakWord;

  const LearnTrapContextCards({
    super.key,
    required this.item,
    required this.onPlayContext,
    this.onSpeakWord,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.commonTrap.wrong.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            key: const Key('learn_common_trap_card'),
            padding: EdgeInsets.all(14.r),
            decoration: ElitePhaseHelper.cardDecoration(
              context,
              borderAccent: AppColors.rose500,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Common Mistake',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: roseInk,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.rose500.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.close_rounded,
                            size: 14.sp,
                            color: roseInk,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            item.commonTrap.wrong,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: roseInk,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16.sp,
                      color: mutedInk,
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_rounded,
                            size: 14.sp,
                            color: emeraldInk,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            item.word,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: emeraldInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                Text(
                  item.commonTrap.why,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    color: primaryInk,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 6.h),
                _translateBar(
                  text: item.commonTrap.why,
                  accent: roseInk,
                  buttonKey: const Key('learn_trap_translate_button'),
                ),
              ],
            ),
          ),
        ],
        if (item.realLifeContext.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            key: const Key('learn_context_card'),
            padding: EdgeInsets.all(14.r),
            decoration: ElitePhaseHelper.cardDecoration(
              context,
              borderAccent: CategoryColors.eliteMastery,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Real-Life Example',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: categoryInk,
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.realLifeContext,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.5.sp,
                          fontWeight: FontWeight.w500,
                          color: primaryInk,
                          height: 1.4,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    ScaleButton(
                      key: const Key('learn_context_audio_button'),
                      onTap: onPlayContext,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: CategoryColors.eliteMastery.withValues(
                            alpha: 0.14,
                          ),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.campaign_rounded,
                          size: 20.r,
                          color: categoryInk,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.memoryHook.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: CategoryColors.eliteMastery.withValues(
                        alpha: dark ? 0.14 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      item.memoryHook,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: categoryInk,
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  _translateBar(
                    text: item.memoryHook,
                    accent: categoryInk,
                    label: 'Translate tip',
                    buttonKey: const Key('learn_hook_translate_button'),
                  ),
                ],
                SizedBox(height: 6.h),
                _translateBar(
                  text: item.realLifeContext,
                  accent: categoryInk,
                  buttonKey: const Key('learn_context_translate_button'),
                ),
              ],
            ),
          ),
        ],
        if (item.relatedWords.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            key: const Key('learn_word_family_card'),
            padding: EdgeInsets.all(14.r),
            decoration: ElitePhaseHelper.cardDecoration(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Word Family — Tap to Hear',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: mutedInk,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: item.relatedWords
                      .map(
                        (related) => ScaleButton(
                          onTap: () => onSpeakWord?.call(related),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: 48.h),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 10.h,
                              ),
                              decoration: BoxDecoration(
                                color: CategoryColors.eliteMastery.withValues(
                                  alpha: dark ? 0.14 : 0.12,
                                ),
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: CategoryColors.eliteMastery.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.volume_up_rounded,
                                    size: 16.r,
                                    color: categoryInk,
                                  ),
                                  SizedBox(width: 6.w),
                                  Flexible(
                                    child: Text(
                                      related,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 13.5.sp,
                                        fontWeight: FontWeight.w600,
                                        color: primaryInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                SizedBox(height: 6.h),
                _translateBar(
                  text: item.relatedWords.join(', '),
                  accent: categoryInk,
                  label: 'Translate family',
                  buttonKey: const Key('learn_family_translate_button'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _translateBar({
    required String text,
    required Color accent,
    required Key buttonKey,
    String label = 'Translate',
  }) {
    return EliteTranslateBar(
      buttonKey: buttonKey,
      originalText: text,
      accentColor: accent,
      label: label,
      minTouchTarget: 48,
      stopAudioOnToggle: true,
    );
  }
}
