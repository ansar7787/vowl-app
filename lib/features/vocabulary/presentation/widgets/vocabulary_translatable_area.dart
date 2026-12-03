import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';

/// Shared callback signature for custom or test-injected translation triggers.
typedef VocabularyTranslationRunner =
    Future<({String text, String? languageCode})?> Function(String source);

/// Shared render-prop translation wrapper providing 1-click offline translation,
/// translated native TTS playback, locale pre-warming, and 1-tap English toggle.
class VocabularyTranslatableArea extends StatefulWidget {
  final String textToTranslate;
  final Object? resetKey;
  final Color primaryColor;
  final double buttonSize;
  final EdgeInsetsGeometry? bannerMargin;
  final EdgeInsetsGeometry? bannerPadding;
  final double? bannerRadius;
  final double? badgeRadius;
  final double bodyTextHeight;
  final TextStyle? bodyTextStyle;
  final TextStyle? badgeLabelStyle;
  final TextStyle? originalLabelStyle;
  final double? pillIconSize;
  final double? bannerLeadingIconSize;
  final double badgeBgAlphaDark;
  final double bannerBgAlphaLight;
  final double bannerBgAlphaDark;
  final bool showTtsWhenLocaleMissing;
  final VocabularyTranslationRunner? translationRunnerOverride;
  final void Function(String? locale)? onPreWarmLocale;
  final VoidCallback? onStopAudio;
  final String translateTooltip;
  final String backToEnglishSemantic;
  final String showTranslationSemantic;
  final String shortEnglishLabel;
  final String translatedBadgeLabel;
  final String originalEnglishLabel;
  final Widget Function(
    BuildContext context,
    Widget translateAction,
    Widget? translatedBanner,
  )
  builder;

  const VocabularyTranslatableArea({
    super.key,
    required this.textToTranslate,
    this.resetKey,
    required this.primaryColor,
    this.buttonSize = 18,
    this.bannerMargin,
    this.bannerPadding,
    this.bannerRadius,
    this.badgeRadius,
    this.bodyTextHeight = 1.4,
    this.bodyTextStyle,
    this.badgeLabelStyle,
    this.originalLabelStyle,
    this.pillIconSize,
    this.bannerLeadingIconSize,
    this.badgeBgAlphaDark = 0.22,
    this.bannerBgAlphaLight = 0.08,
    this.bannerBgAlphaDark = 0.15,
    this.showTtsWhenLocaleMissing = false,
    this.translationRunnerOverride,
    this.onPreWarmLocale,
    this.onStopAudio,
    this.translateTooltip = 'Translate',
    this.backToEnglishSemantic = 'Back to English',
    this.showTranslationSemantic = 'Show translation',
    this.shortEnglishLabel = 'EN',
    this.translatedBadgeLabel = 'Translated',
    this.originalEnglishLabel = 'Original (EN)',
    required this.builder,
  });

  @override
  State<VocabularyTranslatableArea> createState() =>
      _VocabularyTranslatableAreaState();
}

class _VocabularyTranslatableAreaState
    extends State<VocabularyTranslatableArea> {
  String? _translatedText;
  String? _targetLocale;
  bool _showTranslated = false;

  @override
  void didUpdateWidget(covariant VocabularyTranslatableArea oldWidget) {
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
      if (widget.onPreWarmLocale != null) {
        widget.onPreWarmLocale!(cleanCode);
      } else {
        VocabularyTtsHelper.preWarm(locale: cleanCode);
      }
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
    if (widget.onStopAudio != null) {
      widget.onStopAudio!();
    } else {
      VocabularyTtsHelper.stopAll();
    }
    if (_showTranslated) {
      if (widget.onPreWarmLocale != null) {
        widget.onPreWarmLocale!(null);
      } else {
        VocabularyTtsHelper.preWarm();
      }
    } else if (_targetLocale != null && _targetLocale!.isNotEmpty) {
      if (widget.onPreWarmLocale != null) {
        widget.onPreWarmLocale!(_targetLocale);
      } else {
        VocabularyTtsHelper.preWarm(locale: _targetLocale);
      }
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

    final pillIconSize = widget.pillIconSize ?? 13.r;
    final leadingIconSize = widget.bannerLeadingIconSize ?? 16.r;
    final hasLocale = _targetLocale != null && _targetLocale!.isNotEmpty;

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
                    tooltip: widget.translateTooltip,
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
                ? widget.backToEnglishSemantic
                : widget.showTranslationSemantic,
            child: ScaleButton(
              debounceDuration: const Duration(milliseconds: 120),
              onTap: _toggleBackToEnglishOrTranslated,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: widget.primaryColor.withValues(
                    alpha: isDark ? widget.badgeBgAlphaDark : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(
                    widget.badgeRadius ?? 8.r,
                  ),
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
                      size: pillIconSize,
                      color: isDark ? AppColors.slate50 : widget.primaryColor,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      _showTranslated
                          ? widget.shortEnglishLabel
                          : widget.translatedBadgeLabel,
                      style:
                          widget.badgeLabelStyle ??
                          TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.slate50
                                : widget.primaryColor,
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
            padding:
                widget.bannerPadding ??
                EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: widget.primaryColor.withValues(
                alpha: isDark
                    ? widget.bannerBgAlphaDark
                    : widget.bannerBgAlphaLight,
              ),
              borderRadius: BorderRadius.circular(widget.bannerRadius ?? 12.r),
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
                    size: leadingIconSize,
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
                          style:
                              widget.bodyTextStyle ??
                              TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.sp,
                                height: widget.bodyTextHeight,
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
                              size: pillIconSize,
                              color: isDark
                                  ? AppColors.slate200
                                  : widget.primaryColor,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              widget.originalEnglishLabel,
                              style:
                                  widget.originalLabelStyle ??
                                  TextStyle(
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
                if (hasLocale || widget.showTtsWhenLocaleMissing) ...[
                  SizedBox(width: 8.w),
                  TtsSpeakerButtonWidget(
                    text: _translatedText!,
                    locale: hasLocale ? _targetLocale : null,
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
