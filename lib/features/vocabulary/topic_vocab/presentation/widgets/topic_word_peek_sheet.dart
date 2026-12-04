import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_bottom_sheet_frame.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translatable_area.dart';

/// Bottom sheet dialog providing quick contextual definitions, pronunciation,
/// and 1-click offline AI translation when a learner long-presses a word tile in the matrix.
class TopicWordPeekSheet extends StatefulWidget {
  final String word;
  final String? definition;
  final String? categoryHint;
  final Color accentColor;

  const TopicWordPeekSheet({
    super.key,
    required this.word,
    this.definition,
    this.categoryHint,
    required this.accentColor,
  });

  /// Displays the peek sheet as a modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String word,
    String? definition,
    String? categoryHint,
    required Color accentColor,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => TopicWordPeekSheet(
        word: word,
        definition: definition,
        categoryHint: categoryHint,
        accentColor: accentColor,
      ),
    );
  }

  @override
  State<TopicWordPeekSheet> createState() => _TopicWordPeekSheetState();
}

class _TopicWordPeekSheetState extends State<TopicWordPeekSheet> {
  @override
  void dispose() {
    VocabularyTtsHelper.stopAll(stopService: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewPadding.bottom > 0
        ? mediaQuery.viewPadding.bottom
        : mediaQuery.padding.bottom;
    final bottomPadding = 20.h + bottomInset;
    final translatableText =
        widget.definition != null && widget.definition!.isNotEmpty
        ? '${widget.word}: ${widget.definition}'
        : widget.word;

    return VocabularyTranslatableArea(
      textToTranslate: translatableText,
      resetKey: '${widget.word}|${widget.definition ?? ""}',
      primaryColor: AppColors.emerald500,
      buttonSize: 20,
      bannerMargin: EdgeInsets.only(bottom: 12.h),
      onPreWarmLocale: (locale) => VocabularyTtsHelper.preWarm(locale: locale),
      onStopAudio: () => VocabularyTtsHelper.stopAll(),
      builder: (context, translateAction, translatedBanner) {
        return VocabularyBottomSheetFrame(
          maxHeightFraction: null,
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, bottomPadding),
          dragHandleWidth: 36,
          dragHandleColor: isDark ? Colors.white24 : Colors.black12,
          dragHandleBottomSpacing: 16,
          border: Border.all(
            color: widget.accentColor.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20.r,
              offset: const Offset(0, -4),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Word Header + Pronunciation + Cached 1-Tap Translate Action
              Row(
                children: [
                  Expanded(
                    child: AutoSizeText(
                      widget.word,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  translateAction,
                  SizedBox(width: 6.w),
                  TtsSpeakerButtonWidget(
                    text: widget.word,
                    color: widget.accentColor,
                    size: 32.r,
                  ),
                ],
              ),
              SizedBox(height: 8.h),

              // Category hint chip if available
              if (widget.categoryHint != null &&
                  widget.categoryHint!.isNotEmpty) ...[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.hub_rounded,
                        size: 14.r,
                        color: widget.accentColor,
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        'Theme: ${widget.categoryHint}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: widget.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
              ],

              // Definition / Usage note
              if (widget.definition != null &&
                  widget.definition!.isNotEmpty) ...[
                Text(
                  widget.definition!,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 12.h),
              ],

              // 1-Click AI Offline Translated Output Banner
              ?translatedBanner,

              // Dismiss Button
              SizedBox(
                width: double.infinity,
                child: ScaleButton(
                  onTap: () {
                    VocabularyTtsHelper.stopAll(stopService: true);
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF475569)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Text(
                      'Got it',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF334155),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
