import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_mastery_controller.dart';

/// Top HUD strip showing combo multiplier, pair progress, voice toggle, and Vault.
class MasterySolvedPairsStrip extends StatelessWidget {
  final int comboStreak;
  final int totalPairs;
  final List<OppositePair> solvedPairs;
  final Color primaryColor;
  final bool isTileVoiceEnabled;
  final VoidCallback? onToggleVoice;
  final int weakPairsCount;
  final VoidCallback? onOpenVault;

  const MasterySolvedPairsStrip({
    super.key,
    required this.comboStreak,
    required this.totalPairs,
    required this.solvedPairs,
    required this.primaryColor,
    this.isTileVoiceEnabled = true,
    this.onToggleVoice,
    this.weakPairsCount = 0,
    this.onOpenVault,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final multiplier = comboStreak >= 5 ? 3 : (comboStreak >= 3 ? 2 : 1);
    final isHot = comboStreak >= 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                context.tr(
                  'antonym_search_ui.mastery_pairs_progress',
                  args: ['${solvedPairs.length}', '$totalPairs'],
                  fallback: 'Pairs ${solvedPairs.length}/$totalPairs',
                ),
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
            ),
            if (weakPairsCount > 0 && onOpenVault != null)
              ScaleButton(
                onTap: onOpenVault,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(
                      alpha: isDark ? 0.18 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: AppColors.amber500.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bookmarks_rounded,
                        size: 14.r,
                        color: AppColors.amber500,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        context.tr(
                          'antonym_search_ui.mastery_vault_chip',
                          args: ['$weakPairsCount'],
                          fallback: 'Review $weakPairsCount',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.amber200
                              : AppColors.amber900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (onToggleVoice != null)
              Semantics(
                button: true,
                label: 'Toggle tile pronunciation audio',
                child: ScaleButton(
                  onTap: onToggleVoice,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isTileVoiceEnabled
                                  ? AppColors.indigo500
                                  : AppColors.slate500)
                              .withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      isTileVoiceEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      size: 15.r,
                      color: isTileVoiceEnabled
                          ? AppColors.indigo500
                          : AppColors.slate400,
                    ),
                  ),
                ),
              ),
            Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: (isHot ? AppColors.amber500 : AppColors.indigo500)
                        .withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: (isHot ? AppColors.amber500 : AppColors.indigo500)
                          .withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isHot
                            ? Icons.local_fire_department_rounded
                            : Icons.bolt_rounded,
                        size: 15.r,
                        color: isHot ? AppColors.amber500 : AppColors.indigo500,
                      ),
                      SizedBox(width: 4.w),
                      Flexible(
                        child: Text(
                          multiplier > 1
                              ? context.tr(
                                  'antonym_search_ui.mastery_streak_multiplier',
                                  args: ['$comboStreak', '$multiplier'],
                                  fallback:
                                      'Streak $comboStreak (${multiplier}x)',
                                )
                              : context.tr(
                                  'antonym_search_ui.mastery_streak',
                                  args: ['$comboStreak'],
                                  fallback: 'Streak $comboStreak',
                                ),
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: isHot
                                ? AppColors.amber500
                                : AppColors.indigo500,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                .animate(key: ValueKey(comboStreak))
                .scale(
                  begin: const Offset(0.92, 0.92),
                  end: const Offset(1.0, 1.0),
                  duration: 180.ms,
                  curve: Curves.easeOutBack,
                ),
          ],
        ),
        if (totalPairs > 0) ...[
          SizedBox(height: 8.h),
          Row(
            children: List.generate(totalPairs, (i) {
              final filled = i < solvedPairs.length;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.only(right: i < totalPairs - 1 ? 6.w : 0),
                  height: 6.h,
                  decoration: BoxDecoration(
                    color: filled
                        ? AppColors.emerald500
                        : (isDark ? AppColors.slate800 : AppColors.slate200),
                    borderRadius: BorderRadius.circular(999.r),
                  ),
                ),
              );
            }),
          ),
        ],
        if (solvedPairs.isNotEmpty) ...[
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: solvedPairs.map((pair) {
              return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald500.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: AppColors.emerald500.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 14.r,
                          color: AppColors.emerald500,
                        ),
                        SizedBox(width: 5.w),
                        Text(
                          '${pair.left} ↔ ${pair.right}',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.emerald500,
                          ),
                        ),
                      ],
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 160.ms)
                  .scale(
                    begin: const Offset(0.9, 0.9),
                    end: const Offset(1.0, 1.0),
                    duration: 180.ms,
                  );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
