import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';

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
            fallback: 'Listen to natural sentence',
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
                  fallback: 'Toggle slow pronunciation',
                ),
                toggled: isSlowSpeech,
                button: true,
                child: AnimatedContainer(
                  key: slowButtonKey,
                  duration: const Duration(milliseconds: 160),
                  constraints: BoxConstraints(minWidth: 48.w, minHeight: 48.h),
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  decoration: BoxDecoration(
                    color: isSlowSpeech
                        ? AppColors.amber500.withValues(
                            alpha: isDark ? 0.24 : 0.14,
                          )
                        : (isDark
                              ? AppColors.slate800
                              : AppColors.slate100.withValues(alpha: 0.9)),
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(
                      color: isSlowSpeech
                          ? AppColors.amber500
                          : (isDark ? AppColors.slate700 : AppColors.slate300),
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
                            : (isDark
                                  ? AppColors.slate300
                                  : AppColors.slate700),
                      ),
                      SizedBox(width: 4.w),
                      Flexible(
                        child: Text(
                          context.tr(
                            'contextual_usage_ui.slow_speed',
                            fallback: 'Slow',
                          ),
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w700,
                            color: isSlowSpeech
                                ? (isDark
                                      ? Colors.amber.shade200
                                      : Colors.amber.shade900)
                                : (isDark
                                      ? AppColors.slate300
                                      : AppColors.slate700),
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
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: isSpeaking ? 0.28 : (isDark ? 0.2 : 0.1),
                  ),
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(
                    color: accent.withValues(alpha: isSpeaking ? 0.8 : 0.35),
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
                      size: 20.r,
                    ),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        listenText,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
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
