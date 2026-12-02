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
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';

/// Inline translation trigger with Back-to-English toggle, budget-device TTS
/// pre-warming for the target language, and translated audio playback.
class ContextTranslateBar extends StatefulWidget {
  final String originalText;
  final Color accentColor;
  final String? label;

  const ContextTranslateBar({
    super.key,
    required this.originalText,
    this.accentColor = AppColors.indigo500,
    this.label,
  });

  @override
  State<ContextTranslateBar> createState() => _ContextTranslateBarState();
}

class _ContextTranslateBarState extends State<ContextTranslateBar> {
  final ValueNotifier<String?> _translatedText = ValueNotifier(null);
  final ValueNotifier<String?> _targetLanguageCode = ValueNotifier(null);
  final ValueNotifier<bool> _showTranslated = ValueNotifier(false);

  @override
  void didUpdateWidget(covariant ContextTranslateBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.originalText != widget.originalText) {
      _translatedText.value = null;
      _targetLanguageCode.value = null;
      _showTranslated.value = false;
    }
  }

  @override
  void dispose() {
    _translatedText.dispose();
    _targetLanguageCode.dispose();
    _showTranslated.dispose();
    super.dispose();
  }

  void _onTranslated(String text, [String? langCode]) {
    if (!mounted) return;
    _translatedText.value = text;
    if (langCode != null && langCode.isNotEmpty) {
      _targetLanguageCode.value = langCode;
      preWarmContextTts(locale: langCode);
    }
    _showTranslated.value = true;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.originalText.trim().isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _translatedText,
        _targetLanguageCode,
        _showTranslated,
      ]),
      builder: (context, _) {
        final translated = _translatedText.value;
        final langCode = _targetLanguageCode.value;
        final showTranslated = _showTranslated.value;
        final hasTranslation = translated != null && translated.isNotEmpty;
        final labelText =
            widget.label ??
            context.tr(
              'contextual_usage_ui.translate_label',
              fallback: 'Translate',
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
                TranslateButtonWidget(
                  originalText: widget.originalText,
                  iconSize: 18.r,
                  iconColor: showTranslated && hasTranslation
                      ? AppColors.emerald500
                      : widget.accentColor,
                  label: labelText,
                  labelStyle: ContextualUsageTokens.label(
                    showTranslated && hasTranslation
                        ? AppColors.emerald500
                        : (isDark ? Colors.white : AppColors.slate800),
                    weight: FontWeight.w600,
                  ),
                  backgroundColor:
                      (showTranslated && hasTranslation
                              ? AppColors.emerald500
                              : widget.accentColor)
                          .withValues(alpha: isDark ? 0.14 : 0.08),
                  borderColor:
                      (showTranslated && hasTranslation
                              ? AppColors.emerald500
                              : widget.accentColor)
                          .withValues(alpha: 0.28),
                  borderRadius: ContextualUsageTokens.tagRadius,
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  onTranslationComplete: _onTranslated,
                  onTranslationWithLanguage: _onTranslated,
                ),
                if (hasTranslation)
                  Semantics(
                    button: true,
                    toggled: showTranslated,
                    label: showTranslated
                        ? context.tr(
                            'contextual_usage_ui.back_to_english',
                            fallback: 'Back to English',
                          )
                        : context.tr(
                            'contextual_usage_ui.show_translation',
                            fallback: 'Show translation',
                          ),
                    child: ScaleButton(
                      debounceDuration: const Duration(milliseconds: 160),
                      onTap: () {
                        unawaited(TtsSpeakerButtonWidget.stopAll());
                        _showTranslated.value = !showTranslated;
                      },
                      child: Container(
                        constraints: BoxConstraints(minHeight: 44.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                            ContextualUsageTokens.tagRadius,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.swap_horiz_rounded,
                              size: 15.r,
                              color: widget.accentColor,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              showTranslated
                                  ? context.tr(
                                      'contextual_usage_ui.back_to_english',
                                      fallback: 'Back to English',
                                    )
                                  : context.tr(
                                      'contextual_usage_ui.show_translation',
                                      fallback: 'Show translation',
                                    ),
                              style: ContextualUsageTokens.label(
                                widget.accentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (showTranslated && hasTranslation) ...[
              SizedBox(height: 6.h),
              Container(
                padding: ContextualUsageTokens.innerPadding,
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(
                    alpha: isDark ? 0.14 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(
                    ContextualUsageTokens.innerRadius,
                  ),
                  border: Border.all(
                    color: AppColors.emerald500.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        translated,
                        softWrap: true,
                        style: ContextualUsageTokens.body(
                          isDark ? AppColors.emerald400 : AppColors.slate800,
                        ).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                    if (langCode != null && langCode.isNotEmpty) ...[
                      SizedBox(width: 8.w),
                      TtsSpeakerButtonWidget(
                        text: translated,
                        locale: langCode,
                        color: AppColors.emerald500,
                        size: 18.r,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Safe budget-device pre-warming helper shared across Learn, Practice, and Mastery.
void preWarmContextTts({String locale = 'en-US'}) {
  if (!di.sl.isRegistered<TtsService>()) return;
  try {
    final future = di.sl<TtsService>().preWarm(locale: locale);
    unawaited(future);
  } catch (_) {}
}
