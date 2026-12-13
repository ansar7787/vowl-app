import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_translate_bar.dart';

/// Individual interactive story sentence card for Break & Link Lab with inline
/// phrase highlighting, 1-tap sentence audio, and native translation toggle.
class StoryLearnLineCard extends StatelessWidget {
  final int position;
  final String sentence;
  final bool isOutOfPlace;
  final String? highlightPhrase;

  const StoryLearnLineCard({
    super.key,
    required this.position,
    required this.sentence,
    required this.isOutOfPlace,
    required this.highlightPhrase,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final accent = isOutOfPlace ? AppColors.rose500 : AppColors.indigo500;
    final span = StoryBuilderController.splitHighlightSpan(
      sentence,
      highlightPhrase,
    );

    return Container(
      key: Key('learn_line_card_$position'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: isOutOfPlace
            ? AppColors.rose500.withValues(alpha: dark ? 0.14 : 0.08)
            : (dark ? AppColors.slate900 : Colors.white),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: highlightPhrase != null
              ? AppColors.indigo500
              : (isOutOfPlace
                    ? AppColors.rose500
                    : (dark ? AppColors.slate700 : AppColors.slate200)),
          width: (highlightPhrase != null || isOutOfPlace) ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26.r,
                height: 26.r,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: dark ? 0.22 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${position + 1}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: ElitePhaseHelper.accentInk(
                      context,
                      isOutOfPlace ? AppColors.rose500 : AppColors.indigo400,
                      isOutOfPlace ? AppColors.rose700 : AppColors.indigo600,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      height: 1.45,
                      color: primaryInk,
                      fontWeight: FontWeight.w400,
                    ),
                    children: [
                      TextSpan(text: span.before),
                      if (span.match.isNotEmpty)
                        TextSpan(
                          text: span.match,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ElitePhaseHelper.accentInk(
                              context,
                              AppColors.indigo400,
                              AppColors.indigo600,
                            ),
                            backgroundColor: AppColors.indigo500.withValues(
                              alpha: dark ? 0.2 : 0.1,
                            ),
                          ),
                        ),
                      TextSpan(text: span.after),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              Semantics(
                button: true,
                label: 'Listen to line ${position + 1}',
                child: ScaleButton(
                  key: Key('learn_line_audio_$position'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () =>
                      ElitePhaseHelper.playAudio(sentence, speed: 0.44),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.volume_up_rounded,
                        size: 18.r,
                        color: ElitePhaseHelper.accentInk(
                          context,
                          AppColors.indigo400,
                          AppColors.indigo600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StoryTranslateBar(
            text: sentence,
            margin: EdgeInsets.only(top: 4.h, left: 36.w),
          ),
        ],
      ),
    );
  }
}
