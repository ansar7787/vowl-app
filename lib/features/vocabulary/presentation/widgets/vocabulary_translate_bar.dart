import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';

/// Shared inline native-language translation bar for Vocabulary Learn & Practice
/// screens, providing a full-row clickable translate pill, back-to-English toggle,
/// and translated TTS playback.
class VocabularyTranslateBar extends StatefulWidget {
  final String originalText;
  final Color accentColor;
  final String label;
  final String backToEnglishLabel;
  final String showTranslationLabel;
  final Key? buttonKey;
  final Key? toggleKey;
  final Key? translatedBoxKey;
  final double? minTouchTarget;
  final bool allowTapBoxToCollapse;
  final bool preWarmOnTranslate;
  final bool stopAudioOnToggle;
  final EdgeInsetsGeometry? buttonPadding;
  final EdgeInsetsGeometry? boxPadding;
  final double? bodyFontSize;
  final double bodyLineHeight;
  final Color? emeraldColor;
  final Color? lightBodyColor;
  final Color? labelColor;
  final double toggleRadius;
  final EdgeInsetsGeometry? togglePadding;
  final Duration toggleDebounceDuration;

  const VocabularyTranslateBar({
    super.key,
    required this.originalText,
    required this.accentColor,
    this.label = 'Translate',
    this.backToEnglishLabel = 'Back to English',
    this.showTranslationLabel = 'Show translation',
    this.buttonKey,
    this.toggleKey,
    this.translatedBoxKey,
    this.minTouchTarget,
    this.allowTapBoxToCollapse = true,
    this.preWarmOnTranslate = true,
    this.stopAudioOnToggle = false,
    this.buttonPadding,
    this.boxPadding,
    this.bodyFontSize,
    this.bodyLineHeight = 1.35,
    this.emeraldColor,
    this.lightBodyColor,
    this.labelColor,
    this.toggleRadius = 8,
    this.togglePadding,
    this.toggleDebounceDuration = const Duration(milliseconds: 180),
  });

  @override
  State<VocabularyTranslateBar> createState() => _VocabularyTranslateBarState();
}

class _VocabularyTranslateBarState extends State<VocabularyTranslateBar> {
  String? _translatedText;
  String? _targetLanguageCode;
  bool _showTranslated = false;

  @override
  void didUpdateWidget(covariant VocabularyTranslateBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.originalText != widget.originalText) {
      _translatedText = null;
      _targetLanguageCode = null;
      _showTranslated = false;
    }
  }

  void _onTranslated(String text, [String? langCode]) {
    if (!mounted) return;
    final cleanCode = langCode?.trim();
    if (cleanCode != null && cleanCode.isNotEmpty && widget.preWarmOnTranslate) {
      VocabularyTtsHelper.preWarm(locale: cleanCode);
    }
    setState(() {
      _translatedText = text;
      if (cleanCode != null && cleanCode.isNotEmpty) {
        _targetLanguageCode = cleanCode;
      }
      _showTranslated = true;
    });
  }

  void _toggleVisibility() {
    if (widget.stopAudioOnToggle) {
      VocabularyTtsHelper.stopAll();
    }
    setState(() => _showTranslated = !_showTranslated);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.originalText.trim().isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasTranslation =
        _translatedText != null && _translatedText!.isNotEmpty;
    final emerald = widget.emeraldColor ?? AppColors.emerald500;

    final Widget translatePill = Tooltip(
      message: 'Translate',
      child: TranslateButtonWidget(
        key: widget.buttonKey,
        originalText: widget.originalText,
        iconSize: 18.r,
        iconColor: _showTranslated && hasTranslation
            ? emerald
            : widget.accentColor,
        padding:
            widget.buttonPadding ??
            EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
        label: widget.label,
        labelStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color:
              widget.labelColor ??
              (isDark ? AppColors.slate300 : AppColors.slate600),
        ),
        borderRadius: 10,
        onTranslationComplete: _onTranslated,
        onTranslationWithLanguage: _onTranslated,
      ),
    );

    final Widget wrappedAction = widget.minTouchTarget != null
        ? ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: widget.minTouchTarget!,
              minHeight: widget.minTouchTarget!,
            ),
            child: translatePill,
          )
        : translatePill;

    final Widget resultBox = Container(
      key: widget.translatedBoxKey,
      padding: widget.boxPadding ?? EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: emerald.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: emerald.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              _translatedText ?? '',
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: widget.bodyFontSize ?? 14.sp,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppColors.emerald400
                    : (widget.lightBodyColor ?? AppColors.slate800),
                height: widget.bodyLineHeight,
              ),
            ),
          ),
          if (_targetLanguageCode != null &&
              _targetLanguageCode!.isNotEmpty) ...[
            SizedBox(width: 8.w),
            TtsSpeakerButtonWidget(
              text: _translatedText!,
              locale: _targetLanguageCode,
              color: emerald,
              size: 18.r,
            ),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            wrappedAction,
            if (hasTranslation)
              ScaleButton(
                key: widget.toggleKey,
                debounceDuration: widget.toggleDebounceDuration,
                onTap: _toggleVisibility,
                child: Container(
                  constraints: widget.minTouchTarget != null
                      ? BoxConstraints(minHeight: widget.minTouchTarget!)
                      : null,
                  padding:
                      widget.togglePadding ??
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(widget.toggleRadius.r),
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
                      Flexible(
                        child: Text(
                          _showTranslated
                              ? widget.backToEnglishLabel
                              : widget.showTranslationLabel,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: widget.accentColor,
                          ),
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
          widget.allowTapBoxToCollapse
              ? GestureDetector(
                  onTap: () => setState(() => _showTranslated = false),
                  child: resultBox,
                )
              : resultBox,
        ],
      ],
    );
  }
}
