import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/antonym_translatable_area.dart';

/// Expandable nuance drawer highlighting close-cousin traps and native speaker tips.
class LearnConfusableDrawer extends StatelessWidget {
  final String confusableWord;
  final String confusableNote;
  final String nativeTip;
  final String cefr;
  final String noteLanguageCode;
  final String? localizedConfusableNote;
  final String? localizedNativeTip;
  final bool isExpanded;
  final VoidCallback onToggle;

  const LearnConfusableDrawer({
    super.key,
    required this.confusableWord,
    required this.confusableNote,
    required this.nativeTip,
    this.cefr = 'A2',
    this.noteLanguageCode = 'en',
    this.localizedConfusableNote,
    this.localizedNativeTip,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasLocalizedConfusable =
        localizedConfusableNote != null &&
        localizedConfusableNote!.isNotEmpty &&
        noteLanguageCode.toLowerCase() != 'en';
    final displayConfusableNote = hasLocalizedConfusable
        ? localizedConfusableNote!
        : confusableNote;
    final hasLocalizedTip =
        localizedNativeTip != null &&
        localizedNativeTip!.isNotEmpty &&
        noteLanguageCode.toLowerCase() != 'en';
    final displayNativeTip = hasLocalizedTip ? localizedNativeTip! : nativeTip;
    final confusableLocale = hasLocalizedConfusable ? noteLanguageCode : null;
    final tipLocale = hasLocalizedTip ? noteLanguageCode : null;
    final a2CoachTip = cefr.toUpperCase() == 'A2'
        ? context.tr(
            'antonym_search_ui.learn_a2_coach_tip',
            fallback: 'Tip: Read both examples and listen before practicing.',
          )
        : '';
    final tipTranslatableText = a2CoachTip.isNotEmpty
        ? '$displayNativeTip\n\n$a2CoachTip'
        : displayNativeTip;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (confusableWord.isNotEmpty) ...[
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: AppColors.amber500.withValues(alpha: isDark ? 0.14 : 0.1),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: AppColors.amber500.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScaleButton(
                  onTap: onToggle,
                  child: Container(
                    constraints: BoxConstraints(minHeight: 32.h),
                    color: Colors.transparent,
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: amberAccent,
                          size: 20.r,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(
                                  'antonym_search_ui.learn_confusable_title',
                                  args: [confusableWord],
                                  fallback: 'Similar word: $confusableWord',
                                ),
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.amber200
                                      : AppColors.amber900,
                                ),
                              ),
                              if (!isExpanded)
                                Text(
                                  context.tr(
                                    'antonym_search_ui.learn_confusable_tap_hint',
                                    fallback: 'Tap to see the difference',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? AppColors.amber200.withValues(
                                            alpha: 0.78,
                                          )
                                        : AppColors.amber900.withValues(
                                            alpha: 0.72,
                                          ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: isDark
                              ? AppColors.amber200
                              : AppColors.amber600,
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: isExpanded
                      ? AntonymTranslatableArea(
                          textToTranslate: displayConfusableNote,
                          primaryColor: amberAccent,
                          buttonSize: 17,
                          builder:
                              (context, translateAction, translatedBanner) =>
                                  Padding(
                                    padding: EdgeInsets.only(top: 10.h),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                displayConfusableNote,
                                                softWrap: true,
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  fontSize: 14.sp,
                                                  height: 1.45,
                                                  color: isDark
                                                      ? AppColors.slate200
                                                      : AppColors.slate800,
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: 6.w),
                                            TtsSpeakerButtonWidget(
                                              text: displayConfusableNote,
                                              locale: confusableLocale,
                                              color: amberAccent,
                                              size: 16,
                                            ),
                                            SizedBox(width: 4.w),
                                            translateAction,
                                          ],
                                        ),
                                        ?translatedBanner,
                                      ],
                                    ),
                                  ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
        ],
        if (displayNativeTip.isNotEmpty)
          AntonymTranslatableArea(
            textToTranslate: tipTranslatableText,
            primaryColor: AppColors.indigo500,
            buttonSize: 17,
            builder: (context, translateAction, translatedBanner) => Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.indigo500.withValues(
                  alpha: isDark ? 0.14 : 0.08,
                ),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.indigo500.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.tips_and_updates_rounded,
                        color: AppColors.indigo500,
                        size: 18.r,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          displayNativeTip,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            height: 1.45,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? AppColors.slate200
                                : AppColors.slate800,
                          ),
                        ),
                      ),
                      SizedBox(width: 6.w),
                      TtsSpeakerButtonWidget(
                        text: tipTranslatableText,
                        locale: tipLocale,
                        color: AppColors.indigo500,
                        size: 16,
                      ),
                      SizedBox(width: 4.w),
                      translateAction,
                    ],
                  ),
                  if (a2CoachTip.isNotEmpty) ...[
                    SizedBox(height: 8.h),
                    Text(
                      a2CoachTip,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppColors.indigo400
                            : AppColors.indigo600,
                      ),
                    ),
                  ],
                  ?translatedBanner,
                ],
              ),
            ),
          ),
      ],
    );
  }
}
