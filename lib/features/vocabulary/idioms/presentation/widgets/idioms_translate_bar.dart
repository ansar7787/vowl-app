import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';

/// Inline native translation control with back-to-English toggle and translated TTS.
class IdiomsTranslateBar extends StatefulWidget {
  final String originalText;
  final Color accentColor;
  final String label;

  const IdiomsTranslateBar({
    super.key,
    required this.originalText,
    required this.accentColor,
    this.label = 'Translate',
  });

  @override
  State<IdiomsTranslateBar> createState() => _IdiomsTranslateBarState();
}

class _IdiomsTranslateBarState extends State<IdiomsTranslateBar> {
  String? _translatedText;
  String? _targetLanguageCode;
  bool _showTranslated = false;

  @override
  void didUpdateWidget(covariant IdiomsTranslateBar oldWidget) {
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
                TranslateButtonWidget(
                  originalText: widget.originalText,
                  iconSize: 18.r,
                  iconColor: _showTranslated && hasTranslation
                      ? AppColors.emerald500
                      : widget.accentColor,
                  padding: EdgeInsets.all(6.r),
                  onTranslationComplete: _onTranslated,
                  onTranslationWithLanguage: _onTranslated,
                ),
                Flexible(
                  child: Text(
                    widget.label,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.slate300 : AppColors.slate600,
                    ),
                  ),
                ),
              ],
            ),
            if (hasTranslation)
              ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: () => setState(() => _showTranslated = !_showTranslated),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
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
                            ? context.tr(
                                'idioms_game.back_to_english',
                                fallback: 'Back to English',
                              )
                            : context.tr(
                                'idioms_game.show_translation',
                                fallback: 'Show translation',
                              ),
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
          GestureDetector(
            onTap: () => setState(() => _showTranslated = false),
            child: Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: AppColors.emerald500.withValues(
                  alpha: isDark ? 0.14 : 0.08,
                ),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: AppColors.emerald500.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _translatedText!,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppColors.emerald400
                            : AppColors.slate800,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (_targetLanguageCode != null &&
                      _targetLanguageCode!.isNotEmpty) ...[
                    SizedBox(width: 8.w),
                    TtsSpeakerButtonWidget(
                      text: _translatedText!,
                      locale: _targetLanguageCode,
                      color: AppColors.emerald500,
                      size: 18.r,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
