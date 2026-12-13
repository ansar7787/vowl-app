import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_weak_memory_store.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Compact spaced-review refresher showing one missed idiom from an earlier
/// session so learners revisit tricky phrases automatically at zero cost.
class IdiomWeakReviewCard extends StatelessWidget {
  final WeakIdiomEntry entry;
  final VoidCallback onSpeak;
  final VoidCallback onDismiss;

  const IdiomWeakReviewCard({
    super.key,
    required this.entry,
    required this.onSpeak,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );

    return Container(
      key: const Key('practice_weak_review_card'),
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.r),
      decoration: IdiomSurfaceStyle.flatCard(
        context,
        borderColor: catAccent.withValues(alpha: 0.4),
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.replay_circle_filled_rounded,
                size: 17.sp,
                color: catTextInk,
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  '${context.tr('games.idiom_match_earlier_review', fallback: 'Quick refresher from earlier')} • Lv ${entry.fromLevel}',
                  softWrap: true,
                  style: IdiomSurfaceStyle.eyebrowStyle(catTextInk),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            '"${entry.idiom}"',
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: primaryInk,
            ),
          ),
          if (entry.sentence.trim().isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(
              entry.sentence,
              softWrap: true,
              style: IdiomSurfaceStyle.bodyStyle(secondaryInk),
            ),
          ],
          if (entry.note.trim().isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(
              entry.note,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                color: secondaryInk,
                height: 1.4,
              ),
            ),
          ],
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              Semantics(
                button: true,
                label: context.tr(
                  'games.idiom_match_listen_again',
                  fallback: 'Hear it',
                ),
                child: ScaleButton(
                  key: const Key('practice_weak_audio_btn'),
                  onTap: onSpeak,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: catAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: catAccent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 16.sp,
                            color: catTextInk,
                          ),
                          SizedBox(width: 6.w),
                          Flexible(
                            child: Text(
                              context.tr(
                                'games.idiom_match_listen_again',
                                fallback: 'Hear it',
                              ),
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: catTextInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: context.tr(
                  'games.idiom_match_got_it',
                  fallback: 'Got it',
                ),
                child: ScaleButton(
                  key: const Key('practice_weak_dismiss_btn'),
                  onTap: onDismiss,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: AppColors.emerald500),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_rounded,
                            size: 16.sp,
                            color: emeraldInk,
                          ),
                          SizedBox(width: 6.w),
                          Flexible(
                            child: Text(
                              context.tr(
                                'games.idiom_match_got_it',
                                fallback: 'Got it',
                              ),
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: emeraldInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          IdiomSurfaceStyle.translateBar(
            context,
            buttonKey: const Key('practice_weak_translate_button'),
            toggleKey: const Key('practice_weak_translate_toggle'),
            text: [
              entry.idiom,
              if (entry.sentence.trim().isNotEmpty) entry.sentence.trim(),
              if (entry.note.trim().isNotEmpty) entry.note.trim(),
            ].join(' • '),
            accentColor: catTextInk,
          ),
        ],
      ),
    );
  }
}
