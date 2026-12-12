import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_learn_models.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Real Meaning, Literal Trap, Pronunciation Tip, Natural Reply (+ audio),
/// and Avoid-When boundaries for one Learn item.
class IdiomXrayMeaningCard extends StatelessWidget {
  final IdiomLearnItem item;
  final bool meaningRevealed;
  final bool isPlayingReply;
  final VoidCallback? onRevealMeaning;
  final VoidCallback? onSpeakReply;

  const IdiomXrayMeaningCard({
    super.key,
    required this.item,
    this.meaningRevealed = true,
    this.isPlayingReply = false,
    this.onRevealMeaning,
    this.onSpeakReply,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );

    return Container(
      key: const Key('idiom_xray_meaning_card'),
      padding: EdgeInsets.all(16.r),
      decoration: ElitePhaseHelper.cardDecoration(
        context,
        borderAccent: AppColors.emerald500,
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!meaningRevealed && onRevealMeaning != null)
            ScaleButton(
              key: const Key('learn_meaning_shutter'),
              onTap: onRevealMeaning,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: AppColors.emerald500.withValues(
                      alpha: dark ? 0.14 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.emerald500.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.visibility_rounded,
                        size: 18.sp,
                        color: emeraldInk,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'games.idiom_match_real_meaning',
                                fallback: 'REAL MEANING',
                              ),
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w800,
                                color: emeraldInk,
                                letterSpacing: 0.6,
                              ),
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              context.tr(
                                'games.idiom_match_guess_meaning',
                                fallback:
                                    'Picture what this means from the quote above — tap to reveal',
                              ),
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: primaryInk,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            _ContrastLine(
              icon: Icons.lightbulb_rounded,
              label: context.tr(
                'games.idiom_match_real_meaning',
                fallback: 'REAL MEANING',
              ),
              body: item.realMeaning,
              accent: emeraldInk,
              bodyColor: primaryInk,
            ),
          SizedBox(height: 12.h),
          _ContrastLine(
            icon: Icons.warning_amber_rounded,
            label: context.tr(
              'games.idiom_match_literal_trap',
              fallback: 'LITERAL TRAP (NOT THIS)',
            ),
            body: item.literalTrap,
            accent: amberInk,
            bodyColor: secondaryInk,
          ),
          if (item.sayItTip.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            _ContrastLine(
              icon: Icons.graphic_eq_rounded,
              label: context.tr(
                'games.idiom_match_how_to_say',
                fallback: 'HOW TO SAY IT',
              ),
              body: item.sayItTip,
              accent: indigoInk,
              bodyColor: secondaryInk,
            ),
          ],
          if (item.naturalReply.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            _ContrastLine(
              icon: Icons.forum_rounded,
              label: context.tr(
                'games.idiom_match_natural_reply',
                fallback: 'HOW A NATIVE REPLIES',
              ),
              body: '"${item.naturalReply}"',
              accent: emeraldInk,
              bodyColor: primaryInk,
            ),
            if (onSpeakReply != null) ...[
              SizedBox(height: 8.h),
              Padding(
                padding: EdgeInsets.only(left: 25.w),
                child: Semantics(
                  button: true,
                  label: context.tr(
                    'games.idiom_match_hear_reply',
                    fallback: 'Hear reply',
                  ),
                  child: ScaleButton(
                    key: const Key('learn_reply_audio_button'),
                    onTap: onSpeakReply,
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
                          color: AppColors.emerald500.withValues(
                            alpha: dark ? 0.18 : 0.11,
                          ),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: AppColors.emerald500.withValues(
                              alpha: isPlayingReply ? 0.9 : 0.35,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              size: 17.sp,
                              color: emeraldInk,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              context.tr(
                                'games.idiom_match_hear_reply',
                                fallback: 'Hear reply',
                              ),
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
                ),
              ),
            ],
          ],
          if (item.avoidWhen.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            _ContrastLine(
              icon: Icons.do_not_disturb_on_rounded,
              label: context.tr(
                'games.idiom_match_avoid_when',
                fallback: 'WHEN TO AVOID IT',
              ),
              body: item.avoidWhen,
              accent: amberInk,
              bodyColor: secondaryInk,
            ),
          ],
        ],
      ),
    );
  }
}

class _ContrastLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String body;
  final Color accent;
  final Color bodyColor;

  const _ContrastLine({
    required this.icon,
    required this.label,
    required this.body,
    required this.accent,
    required this.bodyColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 2.h),
          child: Icon(icon, size: 17.sp, color: accent),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w800,
                  color: accent,
                  letterSpacing: 0.6,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                body,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.5.sp,
                  color: bodyColor,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
