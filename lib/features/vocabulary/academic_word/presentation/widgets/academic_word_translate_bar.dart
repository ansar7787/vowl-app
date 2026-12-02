import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';

/// Inline native-language translation toggle + translated TTS for Academic Word Learn.
class AcademicWordTranslateBar extends StatefulWidget {
  final String originalText;
  final Color accentColor;
  final String label;

  const AcademicWordTranslateBar({
    super.key,
    required this.originalText,
    required this.accentColor,
    this.label = 'Translate definition & example',
  });

  @override
  State<AcademicWordTranslateBar> createState() =>
      _AcademicWordTranslateBarState();
}

class _AcademicWordTranslateBarState extends State<AcademicWordTranslateBar> {
  String? _translatedText;
  String? _targetLanguageCode;
  bool _showTranslated = false;

  @override
  void didUpdateWidget(covariant AcademicWordTranslateBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.originalText != widget.originalText) {
      _translatedText = null;
      _targetLanguageCode = null;
      _showTranslated = false;
    }
  }

  void _onTranslated(String text, [String? langCode]) {
    if (!mounted) return;
    setState(() {
      _translatedText = text;
      if (langCode != null && langCode.isNotEmpty) {
        _targetLanguageCode = langCode;
        if (di.sl.isRegistered<TtsService>()) {
          try {
            unawaited(di.sl<TtsService>().preWarm(locale: langCode));
          } catch (_) {}
        }
      }
      _showTranslated = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.originalText.trim().isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasTranslation =
        _translatedText != null && _translatedText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AcademicWordConstants.minTouchTarget,
                    minHeight: AcademicWordConstants.minTouchTarget,
                  ),
                  child: Center(
                    child: TranslateButtonWidget(
                      key: const Key('academic_learn_translate_btn'),
                      originalText: widget.originalText,
                      iconSize: 18.r,
                      iconColor: _showTranslated && hasTranslation
                          ? AcademicWordPalette.validEmerald
                          : widget.accentColor,
                      padding: EdgeInsets.all(10.r),
                      onTranslationComplete: _onTranslated,
                      onTranslationWithLanguage: _onTranslated,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AcademicWordPalette.secondaryText(isDark),
                    ),
                  ),
                ),
              ],
            ),
            if (hasTranslation)
              ScaleButton(
                key: const Key('academic_learn_toggle_translation_btn'),
                debounceDuration: const Duration(milliseconds: 160),
                onTap: () => setState(() => _showTranslated = !_showTranslated),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AcademicWordConstants.minTouchTarget,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 14.r,
                        color: widget.accentColor,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        _showTranslated
                            ? 'Back to English'
                            : 'Show translation',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: widget.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (_showTranslated && hasTranslation) ...[
          SizedBox(height: 6.h),
          Container(
            key: const Key('academic_learn_translated_box'),
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: AcademicWordPalette.validEmerald.withValues(
                alpha: isDark ? 0.14 : 0.08,
              ),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: AcademicWordPalette.validEmerald.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    _translatedText!,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? AppColors.emerald400
                          : AcademicWordPalette.primaryText(false),
                      height: 1.4,
                    ),
                  ),
                ),
                if (_targetLanguageCode != null &&
                    _targetLanguageCode!.isNotEmpty) ...[
                  SizedBox(width: 8.w),
                  TtsSpeakerButtonWidget(
                    text: _translatedText!,
                    locale: _targetLanguageCode,
                    color: AcademicWordPalette.validEmerald,
                    size: 18.r,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
