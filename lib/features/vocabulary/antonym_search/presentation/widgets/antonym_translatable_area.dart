import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_tts_helper.dart';

/// Callback signature for custom or test-injected translation triggers.
typedef AntonymTranslationRunner =
    Future<({String text, String? languageCode})?> Function(String source);

/// Stateful wrapper providing 1-click native translation, native TTS audio
/// (with budget-device locale pre-warming), and 1-tap toggle back to English.
class AntonymTranslatableArea extends StatefulWidget {
  final String textToTranslate;
  final Color primaryColor;
  final double buttonSize;
  final EdgeInsetsGeometry? bannerMargin;
  final AntonymTranslationRunner? translationRunnerOverride;
  final Widget Function(
    BuildContext context,
    Widget translateAction,
    Widget? translatedBanner,
  )
  builder;

  const AntonymTranslatableArea({
    super.key,
    required this.textToTranslate,
    required this.primaryColor,
    this.buttonSize = 18,
    this.bannerMargin,
    this.translationRunnerOverride,
    required this.builder,
  });

  @override
  State<AntonymTranslatableArea> createState() =>
      _AntonymTranslatableAreaState();
}

class _AntonymTranslatableAreaState extends State<AntonymTranslatableArea> {
  String? _translatedText;
  String? _targetLocale;
  bool _showTranslated = false;

  @override
  void didUpdateWidget(covariant AntonymTranslatableArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.textToTranslate.trim() != widget.textToTranslate.trim()) {
      _translatedText = null;
      _targetLocale = null;
      _showTranslated = false;
    }
  }

  void _applyTranslation(
    String expectedSource,
    String translated, [
    String? langCode,
  ]) {
    if (!mounted || expectedSource != widget.textToTranslate.trim()) return;
    final cleanCode = langCode?.trim();
    if (cleanCode != null && cleanCode.isNotEmpty) {
      AntonymTtsHelper.preWarm(locale: cleanCode);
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
    AntonymTtsHelper.stopAll();
    if (_showTranslated) {
      AntonymTtsHelper.preWarm();
    } else if (_targetLocale != null && _targetLocale!.isNotEmpty) {
      AntonymTtsHelper.preWarm(locale: _targetLocale);
    }
    setState(() {
      _showTranslated = !_showTranslated;
    });
  }

  Future<void> _runOverrideTranslation(String cleanSource) async {
    final runner = widget.translationRunnerOverride;
    if (runner == null) return;
    final result = await runner(cleanSource);
    if (result != null) {
      _applyTranslation(cleanSource, result.text, result.languageCode);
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
                    onPressed: () => _runOverrideTranslation(cleanSource),
                    icon: Icon(
                      Icons.translate_rounded,
                      size: widget.buttonSize.r,
                      color: isDark ? AppColors.slate300 : widget.primaryColor,
                    ),
                    tooltip: 'Translate',
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.all(2.r),
                  )
                : TranslateButtonWidget(
                    key: ValueKey<String>(cleanSource),
                    originalText: cleanSource,
                    iconSize: widget.buttonSize,
                    iconColor: isDark
                        ? AppColors.slate300
                        : widget.primaryColor,
                    padding: EdgeInsets.all(2.r),
                    onTranslationComplete: (translated) =>
                        _applyTranslation(cleanSource, translated),
                    onTranslationWithLanguage: (translated, code) =>
                        _applyTranslation(cleanSource, translated, code),
                  ),
          )
        : Semantics(
            button: true,
            label: _showTranslated ? 'Back to English' : 'Show translation',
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
                      _showTranslated ? 'EN' : 'Translated',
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
                              'Original (EN)',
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
