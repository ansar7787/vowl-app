import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_tts_helper.dart';

/// Callback signature for custom or test-injected translation triggers.
typedef CollocationTranslationRunner =
    Future<({String text, String? languageCode})?> Function(String source);

/// Stateful wrapper providing 1-tap offline translation, translated native TTS
/// with budget-device pre-warming, and 1-tap toggle back to English.
class CollocationTranslatableArea extends StatefulWidget {
  final String textToTranslate;
  final Object? resetKey;
  final Color primaryColor;
  final double buttonSize;
  final EdgeInsetsGeometry? bannerMargin;
  final CollocationTranslationRunner? translationRunnerOverride;
  final Widget Function(
    BuildContext context,
    Widget translateAction,
    Widget? translatedBanner,
  )
  builder;

  const CollocationTranslatableArea({
    super.key,
    required this.textToTranslate,
    this.resetKey,
    required this.primaryColor,
    this.buttonSize = 18,
    this.bannerMargin,
    this.translationRunnerOverride,
    required this.builder,
  });

  @override
  State<CollocationTranslatableArea> createState() =>
      _CollocationTranslatableAreaState();
}

class _CollocationTranslatableAreaState
    extends State<CollocationTranslatableArea> {
  String? _translatedText;
  String? _targetLocale;
  bool _showTranslated = false;

  @override
  void didUpdateWidget(covariant CollocationTranslatableArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldReset = (widget.resetKey != null || oldWidget.resetKey != null)
        ? oldWidget.resetKey != widget.resetKey
        : oldWidget.textToTranslate.trim() != widget.textToTranslate.trim();
    if (shouldReset) {
      _translatedText = null;
      _targetLocale = null;
      _showTranslated = false;
    }
  }

  void _applyTranslation(
    String expectedSource,
    Object? expectedResetKey,
    String translated, [
    String? langCode,
  ]) {
    if (!mounted) return;
    final stillValid = (widget.resetKey != null || expectedResetKey != null)
        ? widget.resetKey == expectedResetKey
        : expectedSource == widget.textToTranslate.trim();
    if (!stillValid) return;
    final cleanCode = langCode?.trim();
    if (cleanCode != null && cleanCode.isNotEmpty) {
      CollocationsTtsHelper.preWarm(locale: cleanCode);
    }
    setState(() {
      _translatedText = translated;
      if (cleanCode != null && cleanCode.isNotEmpty) {
        _targetLocale = cleanCode;
      }
      _showTranslated = true;
    });
  }

  void _toggleBackToEnglishOrTranslated() {
    CollocationsTtsHelper.stopAll();
    if (_showTranslated) {
      CollocationsTtsHelper.preWarm();
    } else if (_targetLocale != null && _targetLocale!.isNotEmpty) {
      CollocationsTtsHelper.preWarm(locale: _targetLocale);
    }
    setState(() {
      _showTranslated = !_showTranslated;
    });
  }

  Future<void> _runOverrideTranslation(
    String cleanSource,
    Object? resetKey,
  ) async {
    final runner = widget.translationRunnerOverride;
    if (runner == null) return;
    final result = await runner(cleanSource);
    if (result != null) {
      _applyTranslation(
        cleanSource,
        resetKey,
        result.text,
        result.languageCode,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanSource = widget.textToTranslate.trim();

    if (cleanSource.isEmpty) {
      return widget.builder(context, const SizedBox.shrink(), null);
    }

    final Widget translateAction = _translatedText == null
        ? Theme(
            data: Theme.of(
              context,
            ).copyWith(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: widget.translationRunnerOverride != null
                ? IconButton(
                    onPressed: () =>
                        _runOverrideTranslation(cleanSource, widget.resetKey),
                    icon: Icon(
                      Icons.translate_rounded,
                      size: widget.buttonSize.r,
                      color: isDark ? AppColors.slate300 : widget.primaryColor,
                    ),
                    tooltip: context.tr(
                      'collocations_ui.translate_tooltip',
                      fallback: 'Translate',
                    ),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.all(2.r),
                  )
                : TranslateButtonWidget(
                    key: ValueKey<String>(
                      widget.resetKey != null
                          ? '${widget.resetKey}'
                          : cleanSource,
                    ),
                    originalText: cleanSource,
                    iconSize: widget.buttonSize,
                    iconColor: isDark
                        ? AppColors.slate300
                        : widget.primaryColor,
                    padding: EdgeInsets.all(2.r),
                    onTranslationComplete: (translated) => _applyTranslation(
                      cleanSource,
                      widget.resetKey,
                      translated,
                    ),
                    onTranslationWithLanguage: (translated, code) =>
                        _applyTranslation(
                          cleanSource,
                          widget.resetKey,
                          translated,
                          code,
                        ),
                  ),
          )
        : Semantics(
            button: true,
            label: _showTranslated
                ? context.tr(
                    'collocations_ui.back_to_en',
                    fallback: 'Back to English',
                  )
                : context.tr(
                    'collocations_ui.show_translation',
                    fallback: 'Show translation',
                  ),
            child: ScaleButton(
              debounceDuration: const Duration(milliseconds: 120),
              onTap: _toggleBackToEnglishOrTranslated,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: widget.primaryColor.withValues(
                    alpha: isDark ? 0.22 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: widget.primaryColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showTranslated
                          ? Icons.undo_rounded
                          : Icons.translate_rounded,
                      size: 13.r,
                      color: isDark ? AppColors.slate50 : widget.primaryColor,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      _showTranslated
                          ? context.tr(
                              'collocations_ui.short_en',
                              fallback: 'EN',
                            )
                          : context.tr(
                              'collocations_ui.translated_badge',
                              fallback: 'Translated',
                            ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.slate50 : widget.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

    final Widget? translatedBanner =
        (_showTranslated && _translatedText != null)
        ? Container(
            width: double.infinity,
            margin: widget.bannerMargin ?? EdgeInsets.only(top: 10.h),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: widget.primaryColor.withValues(
                alpha: isDark ? 0.15 : 0.08,
              ),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: widget.primaryColor.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 2.h),
                  child: Icon(
                    Icons.translate_rounded,
                    size: 16.r,
                    color: isDark ? AppColors.slate50 : widget.primaryColor,
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: GestureDetector(
                    onTap: _toggleBackToEnglishOrTranslated,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _translatedText!,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppColors.slate100
                                : AppColors.slate900,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.undo_rounded,
                              size: 13.r,
                              color: isDark
                                  ? AppColors.slate200
                                  : widget.primaryColor,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              context.tr(
                                'collocations_ui.original_en',
                                fallback: 'Original (EN)',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.slate200
                                    : widget.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (_targetLocale != null && _targetLocale!.isNotEmpty) ...[
                  SizedBox(width: 8.w),
                  TtsSpeakerButtonWidget(
                    text: _translatedText!,
                    locale: _targetLocale,
                    color: widget.primaryColor,
                    size: 18,
                  ),
                ],
              ],
            ),
          )
        : null;

    return widget.builder(context, translateAction, translatedBanner);
  }
}
