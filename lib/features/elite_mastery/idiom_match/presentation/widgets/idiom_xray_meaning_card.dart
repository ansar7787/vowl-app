import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_learn_models.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Real Meaning (with active-recall shutter), Literal contrast, Pronunciation tip,
/// Natural Reply (+ audio), and When-to-Skip notes for one Learn item.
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
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );

    return Container(
      key: const Key('idiom_xray_meaning_card'),
      padding: EdgeInsets.all(16.r),
      decoration: IdiomSurfaceStyle.flatCard(
        context,
        borderColor: AppColors.emerald500.withValues(alpha: dark ? 0.35 : 0.3),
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
                                fallback: 'Real meaning',
                              ),
                              softWrap: true,
                              style: IdiomSurfaceStyle.eyebrowStyle(emeraldInk),
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              context.tr(
                                'games.idiom_match_guess_meaning',
                                fallback:
                                    'Picture what this means from the quote above, then tap to reveal',
                              ),
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w500,
                                color: primaryInk,
                                height: 1.4,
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
                fallback: 'Real meaning',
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
              fallback: 'Not literal',
            ),
            body: item.literalTrap,
            accent: catTextInk,
            bodyColor: secondaryInk,
          ),
          if (item.sayItTip.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            _ContrastLine(
              icon: Icons.graphic_eq_rounded,
              label: context.tr(
                'games.idiom_match_how_to_say',
                fallback: 'How to say it',
              ),
              body: item.sayItTip,
              accent: catTextInk,
              bodyColor: secondaryInk,
            ),
          ],
          if (item.naturalReply.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            _ContrastLine(
              icon: Icons.forum_rounded,
              label: context.tr(
                'games.idiom_match_natural_reply',
                fallback: 'How a native replies',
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
                            alpha: dark ? 0.16 : 0.1,
                          ),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: AppColors.emerald500.withValues(
                              alpha: isPlayingReply ? 0.9 : 0.38,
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
                            Flexible(
                              child: Text(
                                context.tr(
                                  'games.idiom_match_hear_reply',
                                  fallback: 'Hear reply',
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
              ),
            ],
          ],
          if (item.avoidWhen.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            _ContrastLine(
              icon: Icons.do_not_disturb_on_rounded,
              label: context.tr(
                'games.idiom_match_avoid_when',
                fallback: 'When to skip it',
              ),
              body: item.avoidWhen,
              accent: catTextInk,
              bodyColor: secondaryInk,
            ),
          ],
          IdiomSurfaceStyle.translateBar(
            context,
            buttonKey: const Key('learn_meaning_translate_button'),
            toggleKey: const Key('learn_meaning_translate_toggle'),
            text: [
              if (meaningRevealed && item.realMeaning.trim().isNotEmpty)
                item.realMeaning.trim(),
              if (item.literalTrap.trim().isNotEmpty)
                'Not literal: ${item.literalTrap.trim()}',
              if (item.sayItTip.trim().isNotEmpty) item.sayItTip.trim(),
              if (item.naturalReply.trim().isNotEmpty)
                'Reply: ${item.naturalReply.trim()}',
              if (item.avoidWhen.trim().isNotEmpty)
                'Skip: ${item.avoidWhen.trim()}',
            ].join(' • '),
            accentColor: emeraldInk,
          ),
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
                style: IdiomSurfaceStyle.eyebrowStyle(accent),
              ),
              SizedBox(height: 3.h),
              Text(
                body,
                softWrap: true,
                style: IdiomSurfaceStyle.bodyStyle(bodyColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
