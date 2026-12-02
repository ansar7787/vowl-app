import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';

/// Shared Listen / Stop + optional Slow-speed TTS controls for Learn & Practice.
class ContextAudioControls extends StatelessWidget {
  final Color accent;
  final bool isDark;
  final bool isSlowSpeech;
  final VoidCallback onSpeak;
  final VoidCallback? onToggleSlowSpeech;
  final String? listenSemanticsLabel;
  final Key? listenButtonKey;
  final Key? slowButtonKey;

  const ContextAudioControls({
    super.key,
    required this.accent,
    required this.isDark,
    required this.isSlowSpeech,
    required this.onSpeak,
    this.onToggleSlowSpeech,
    this.listenSemanticsLabel,
    this.listenButtonKey,
    this.slowButtonKey,
  });

  @override
  Widget build(BuildContext context) {
    final ValueListenable<bool>? speakingNotifier =
        di.sl.isRegistered<TtsService>()
        ? di.sl<TtsService>().isSpeakingNotifier
        : null;

    Widget buildButtons(bool isSpeaking) {
      final listenText = isSpeaking
          ? context.tr('contextual_usage_ui.playing', fallback: 'Playing')
          : context.tr('contextual_usage_ui.listen', fallback: 'Listen');
      final a11yListen =
          listenSemanticsLabel ??
          context.tr(
            'contextual_usage_ui.listen_sentence_a11y',
            fallback: 'Listen to sentence',
          );

      return Wrap(
        spacing: 6.w,
        runSpacing: 6.h,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (onToggleSlowSpeech != null)
            ScaleButton(
              onTap: onToggleSlowSpeech!,
              child: Semantics(
                label: context.tr(
                  'contextual_usage_ui.slow_toggle_a11y',
                  fallback: 'Play slowly',
                ),
                toggled: isSlowSpeech,
                button: true,
                child: AnimatedContainer(
                  key: slowButtonKey,
                  duration: const Duration(milliseconds: 160),
                  constraints: BoxConstraints(minWidth: 48.w, minHeight: 48.h),
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  decoration: BoxDecoration(
                    color: isSlowSpeech
                        ? AppColors.amber500.withValues(
                            alpha: isDark ? 0.22 : 0.14,
                          )
                        : ContextualUsageTokens.innerSurface(isDark),
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(
                      color: isSlowSpeech
                          ? AppColors.amber500
                          : ContextualUsageTokens.borderNeutral(isDark),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.speed_rounded,
                        size: 16.r,
                        color: isSlowSpeech
                            ? (isDark
                                  ? Colors.amber.shade300
                                  : Colors.amber.shade900)
                            : ContextualUsageTokens.mutedText(isDark),
                      ),
                      SizedBox(width: 4.w),
                      Flexible(
                        child: Text(
                          context.tr(
                            'contextual_usage_ui.slow_speed',
                            fallback: 'Slow',
                          ),
                          softWrap: true,
                          style: ContextualUsageTokens.label(
                            isSlowSpeech
                                ? (isDark
                                      ? Colors.amber.shade200
                                      : Colors.amber.shade900)
                                : ContextualUsageTokens.mutedText(isDark),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ScaleButton(
            onTap: onSpeak,
            debounceDuration: const Duration(milliseconds: 250),
            child: Semantics(
              label: a11yListen,
              button: true,
              child: AnimatedContainer(
                key: listenButtonKey,
                duration: const Duration(milliseconds: 180),
                constraints: BoxConstraints(minWidth: 48.w, minHeight: 48.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: isSpeaking ? 0.24 : (isDark ? 0.18 : 0.1),
                  ),
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(
                    color: accent.withValues(alpha: isSpeaking ? 0.75 : 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSpeaking
                          ? Icons.graphic_eq_rounded
                          : Icons.volume_up_rounded,
                      color: accent,
                      size: 19.r,
                    ),
                    SizedBox(width: 5.w),
                    Flexible(
                      child: Text(
                        listenText,
                        softWrap: true,
                        style: ContextualUsageTokens.label(accent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (speakingNotifier == null) return buildButtons(false);
    return ValueListenableBuilder<bool>(
      valueListenable: speakingNotifier,
      builder: (_, speaking, _) => buildButtons(speaking),
    );
  }
}

/// Shared audio playback helper supporting optional bundled [audioAsset] clips
/// with clean fallback to [TtsService].
Future<void> playOrToggleContextAudio({
  required String text,
  bool slow = false,
  String? audioAsset,
  Future<bool> Function(String assetPath)? assetAudioPlayer,
}) async {
  if (audioAsset != null && audioAsset.isNotEmpty && assetAudioPlayer != null) {
    try {
      final handled = await assetAudioPlayer(audioAsset);
      if (handled) return;
    } catch (_) {}
  }

  if (!di.sl.isRegistered<TtsService>()) return;
  try {
    final tts = di.sl<TtsService>();
    if (tts.isSpeaking) {
      await TtsSpeakerButtonWidget.stopAll();
      return;
    }
    if (text.isEmpty) return;
    await TtsSpeakerButtonWidget.stopAll();
    if (slow) {
      await tts.speak(text, rate: 0.35);
    } else {
      await tts.speak(text);
    }
  } catch (_) {}
}
