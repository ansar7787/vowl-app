import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_translate_bar.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_learn_controller.dart';

/// Common misspelling trap contrast and real-world sentence cards
/// for the Speed Spelling Learn phase.
class LearnTrapContextCards extends StatelessWidget {
  final SpeedSpellingLearnItem item;
  final VoidCallback onPlayContext;

  const LearnTrapContextCards({
    super.key,
    required this.item,
    required this.onPlayContext,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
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
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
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
                  'Watch Out For This Trap',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: roseInk,
                    letterSpacing: 0.4,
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
                              fontWeight: FontWeight.w800,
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
              borderAccent: AppColors.cyan400,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'In Real Life',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: ElitePhaseHelper.accentInk(
                      context,
                      AppColors.cyan400,
                      const Color(0xFF0891B2),
                    ),
                    letterSpacing: 0.4,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.realLifeContext,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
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
                          color: AppColors.cyan400.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.campaign_rounded,
                          size: 20.r,
                          color: ElitePhaseHelper.accentInk(
                            context,
                            AppColors.cyan400,
                            const Color(0xFF0891B2),
                          ),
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
                      color: AppColors.amber400.withValues(
                        alpha: dark ? 0.12 : 0.14,
                      ),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      item.memoryHook,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: amberInk,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: 6.h),
                PhaseTranslateBar(
                  originalText: item.realLifeContext,
                  accentColor: indigoInk,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
