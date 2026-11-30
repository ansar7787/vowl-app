import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_mastery_controller.dart';

/// Audio-enabled solved pairs summary rendered inside [GameFeedbackCard].
class MasteryFeedbackSummary extends StatelessWidget {
  final List<OppositePair> pairs;
  final ValueChanged<String> onSpeakPair;

  const MasteryFeedbackSummary({
    super.key,
    required this.pairs,
    required this.onSpeakPair,
  });

  @override
  Widget build(BuildContext context) {
    if (pairs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            'antonym_search_ui.mastery_tap_pair_hear',
            fallback: 'TAP A PAIR TO HEAR IT ALOUD',
          ),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: AppColors.emerald500,
          ),
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: pairs.map((pair) {
            return ScaleButton(
              onTap: () => onSpeakPair('${pair.left} and ${pair.right}'),
              child: Container(
                constraints: BoxConstraints(minHeight: 40.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.emerald500.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.volume_up_rounded,
                      size: 16.r,
                      color: AppColors.emerald500,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      '${pair.left} ↔ ${pair.right}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.emerald500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
