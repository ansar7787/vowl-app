import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_mastery_controller.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Supplemental TTS pair & trap summary rendered inside Mastery's GameFeedbackCard.
class CollocationMasteryFeedback extends StatelessWidget {
  final VocabularyQuest quest;
  final Color primaryColor;

  const CollocationMasteryFeedback({
    super.key,
    required this.quest,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final pairs = CollocationsMasteryController.extractTargetPairs(quest);
    final traps = quest.wrongCollocations ?? const <String>[];
    if (pairs.isEmpty && traps.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pairs.isNotEmpty)
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: pairs.map((pair) {
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppColors.slate100,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TtsSpeakerButtonWidget(
                      text: pair.fullPair,
                      color: primaryColor,
                      size: 32.r,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        pair.fullPair,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        if (traps.isNotEmpty) ...[
          SizedBox(height: 8.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.tr('collocations_ui.avoid_traps', fallback: 'Avoid:'),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.rose500,
                ),
              ),
              for (final trap in traps)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.rose500.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: AppColors.rose500.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '✕ $trap',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.rose500 : AppColors.rose700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
