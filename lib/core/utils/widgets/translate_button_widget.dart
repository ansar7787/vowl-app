import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/translation_monetization_controller.dart';
import 'package:vowl/core/utils/widgets/language_selection_bottom_sheet.dart';
import 'package:vowl/core/utils/widgets/translation_download_sheet.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// A reusable button that triggers the translation flow.
///
/// Handles:
/// 1. Checking if native language is configured (shows selection sheet if not).
/// 2. Requesting translation (via monetization controller).
/// 3. Showing loading state while translating.
/// 4. Returning the translated string via callback.
class TranslateButtonWidget extends StatefulWidget {
  final String originalText;
  final Function(String translatedText) onTranslationComplete;
  final Function(String translatedText, String? languageCode)?
  onTranslationWithLanguage;
  final double? iconSize;
  final Color? iconColor;
  final EdgeInsetsGeometry? padding;
  final String? label;
  final TextStyle? labelStyle;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? borderRadius;
  final double? minHeight;

  const TranslateButtonWidget({
    super.key,
    required this.originalText,
    required this.onTranslationComplete,
    this.onTranslationWithLanguage,
    this.iconSize,
    this.iconColor,
    this.padding,
    this.label,
    this.labelStyle,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.minHeight,
  });

  @override
  State<TranslateButtonWidget> createState() => _TranslateButtonWidgetState();
}

class _TranslateButtonWidgetState extends State<TranslateButtonWidget> {
  final ValueNotifier<bool> _isTranslating = ValueNotifier(false);

  Future<void> _handleTranslatePress() async {
    // Immediately stop any active TTS narration across the app on tap
    await TtsSpeakerButtonWidget.stopAll();
    _isTranslating.value = true;

    try {
      // 1. Check if they selected a language yet
      final isConfigured = await TranslationService().isLanguageConfigured();
      if (!isConfigured) {
        await TtsSpeakerButtonWidget.stopAll();
        if (!mounted) return;
        await LanguageSelectionBottomSheet.show(context);

        // If they still didn't configure it (dismissed the sheet), abort.
        final recheck = await TranslationService().isLanguageConfigured();
        if (!recheck) {
          _isTranslating.value = false;
          return;
        }
      }

      // 2. Check if we need to show the download UI
      final isDownloaded = await TranslationService().isTargetModelDownloaded();

      // 3. Pass to monetization controller (Free users watch an ad, Premium instantly translates)
      if (!mounted) return;
      await TranslationMonetizationController.attemptTranslation(
        context,
        onSuccess: () async {
          // Immediately silence audio before modal or translation
          await TtsSpeakerButtonWidget.stopAll();
          if (!isDownloaded && mounted) {
            // Show the cool dopamine UI while the model is downloading
            await TranslationDownloadSheet.show(
              context,
              TranslationService().ensureModelDownloaded(),
            );
          }
          // 4. Perform the actual ML Kit translation
          final bcpCode = await TranslationService().getTargetLanguageBcpCode();
          final translated = await TranslationService().translate(
            widget.originalText,
          );
          // Ensure audio remains stopped when translation renders
          await TtsSpeakerButtonWidget.stopAll();
          widget.onTranslationComplete(translated);
          widget.onTranslationWithLanguage?.call(translated, bcpCode);
        },
      );
    } catch (e) {
      if (mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'translation.error',
            fallback: 'Translation failed. Please check internet connection.',
          ),
          type: CustomSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        _isTranslating.value = false;
      }
    }
  }

  @override
  void dispose() {
    _isTranslating.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isTranslating,
      builder: (context, isTranslating, _) {
        final size = (widget.iconSize ?? 24).r;
        final resolvedColor =
            widget.iconColor ?? Theme.of(context).primaryColor;
        final iconWidget = isTranslating
            ? Icon(
                    LucideIcons.sparkles,
                    size: size * 0.85,
                    color: resolvedColor,
                  )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(
                    begin: const Offset(0.8, 0.8),
                    end: const Offset(1.2, 1.2),
                  )
            : Icon(
                LucideIcons.languages,
                size: size,
                color: widget.iconColor ?? Colors.grey,
              );

        if (widget.label != null) {
          final radius = BorderRadius.circular(widget.borderRadius ?? 10.r);
          return Semantics(
            button: true,
            label: widget.label,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isTranslating ? null : _handleTranslatePress,
                borderRadius: radius,
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: widget.minHeight ?? 44.h,
                  ),
                  padding:
                      widget.padding ??
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: widget.backgroundColor ?? Colors.transparent,
                    borderRadius: radius,
                    border: widget.borderColor != null
                        ? Border.all(color: widget.borderColor!)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      iconWidget,
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          widget.label!,
                          softWrap: true,
                          style: widget.labelStyle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (isTranslating) {
          return SizedBox(
            width: size + 6.r,
            height: size + 6.r,
            child: Center(
              child:
                  Icon(
                        LucideIcons.sparkles,
                        size: (size * 0.75),
                        color: resolvedColor,
                      )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scale(
                        begin: const Offset(0.8, 0.8),
                        end: const Offset(1.2, 1.2),
                      ),
            ),
          );
        }

        return IconButton(
          onPressed: _handleTranslatePress,
          icon: iconWidget,
          tooltip: 'Translate',
          constraints: const BoxConstraints(),
          padding: widget.padding ?? EdgeInsets.zero,
        );
      },
    );
  }
}
