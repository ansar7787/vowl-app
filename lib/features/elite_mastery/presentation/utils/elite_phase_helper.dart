import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/data/services/phase_curriculum_loader.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_practice_hint_banner.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';

/// Shared helper for Elite Mastery Learn & Practice screens, connecting the
/// Play Store phased infrastructure ([PhaseCurriculumLoader], [PhaseNavigator],
/// [PhaseScrollbar], [PhaseTtsHelper], [PhaseTranslateBar]) and Light/Dark/Midnight
/// adaptive surfaces into all 4 Elite Mastery games without code duplication.
class ElitePhaseHelper {
  const ElitePhaseHelper._();

  /// Loads batched level quests from `assets/curriculum/elite_mastery/`.
  static Future<List<Map<String, dynamic>>> loadQuests({
    required String gameType,
    required String phase,
    required int level,
    Future<String> Function(String path)? assetLoader,
  }) => PhaseCurriculumLoader.loadRawLevelQuests(
    category: 'elite_mastery',
    gameType: gameType,
    phase: phase,
    level: level,
    assetLoader: assetLoader,
  );

  /// Records phase completion and advances safely via [PhaseNavigator].
  static void completePhase(
    BuildContext context, {
    required String gameType,
    required int level,
    required String phase,
    VoidCallback? onOverrideComplete,
  }) {
    stopAudio();
    playSuccessFeedback();
    PhaseNavigator.completePhase(
      context,
      category: 'elite_mastery',
      gameType: gameType,
      level: level,
      phase: phase,
      onOverrideComplete: onOverrideComplete,
    );
  }

  /// Pre-warms native TTS for zero-lag playback on budget devices.
  static void preWarmTts() => PhaseTtsHelper.preWarm();

  /// Silences active speaker indicators and TTS playback.
  static void stopAudio() => PhaseTtsHelper.stopAll();

  /// Speaks [text] via registered [SoundService] (preserving mute and speed
  /// calibration) or falls back cleanly to [PhaseTtsHelper.speak].
  static void playAudio(String text, {double speed = 0.4}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    PhaseTtsHelper.stopAll();
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      }
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playTts(trimmed, speed: speed);
        return;
      }
    } catch (_) {}
    PhaseTtsHelper.speak(trimmed);
  }

  static void _runHaptic(void Function(HapticService h) action) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        action(di.sl<HapticService>());
      }
    } catch (_) {}
  }

  /// Plays light selection haptic without throwing in bare test harnesses.
  static void playSelectionHaptic() => _runHaptic((h) => h.selection());

  /// Plays light impact haptic without throwing in bare test harnesses.
  static void playLightHaptic() => _runHaptic((h) => h.light());

  /// Plays success haptic without throwing in bare test harnesses.
  static void playSuccessHaptic() => _runHaptic((h) => h.success());

  /// Plays error haptic without throwing in bare test harnesses.
  static void playErrorHaptic() => _runHaptic((h) => h.error());

  /// Plays step-advance click haptic and audio feedback.
  static void playStepFeedback() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      }
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playClick();
      }
    } catch (_) {}
  }

  /// Plays phase-completion haptic and audio celebration.
  static void playSuccessFeedback() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      }
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playCorrect();
      }
    } catch (_) {}
  }

  /// Plays practice check answer feedback.
  static void playAnswerFeedback(bool isCorrect) {
    try {
      if (isCorrect) {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().success();
        }
        if (di.sl.isRegistered<SoundService>()) {
          di.sl<SoundService>().playCorrect();
        }
      } else {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().error();
        }
        if (di.sl.isRegistered<SoundService>()) {
          di.sl<SoundService>().playWrong();
        }
      }
    } catch (_) {}
  }

  /// Smoothly scrolls back to top when switching cards or exercises.
  static void resetScroll(BuildContext context, ScrollController controller) =>
      PhaseScrollbar.resetOffset(context, controller);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color primaryInk(BuildContext context) =>
      isDark(context) ? Colors.white : AppColors.slate900;

  static Color secondaryInk(BuildContext context) =>
      isDark(context) ? AppColors.slate300 : AppColors.slate700;

  static Color mutedInk(BuildContext context) =>
      isDark(context) ? AppColors.slate400 : AppColors.slate600;

  /// High-contrast badge ink that works cleanly over tinted pill backgrounds.
  static Color accentInk(
    BuildContext context,
    Color darkTone,
    Color lightTone,
  ) => isDark(context) ? darkTone : lightTone;

  static Color subCardColor(BuildContext context) =>
      isDark(context) ? AppColors.slate800 : AppColors.slate100;

  static Color subCardBorderColor(BuildContext context) =>
      isDark(context) ? AppColors.slate700 : AppColors.slate200;

  static BoxDecoration cardDecoration(
    BuildContext context, {
    Color? borderAccent,
    double borderAlpha = 0.3,
    double borderWidth = 1,
    double radius = 14,
  }) {
    final dark = isDark(context);
    return BoxDecoration(
      color: dark ? AppColors.slate900 : Colors.white,
      borderRadius: BorderRadius.circular(radius.r),
      border: Border.all(
        color: borderAccent != null
            ? borderAccent.withValues(alpha: dark ? borderAlpha : 0.35)
            : (dark ? AppColors.slate700 : AppColors.slate200),
        width: borderWidth,
      ),
      boxShadow: dark
          ? const []
          : [
              BoxShadow(
                color: AppColors.slate900.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
    );
  }

  static BoxDecoration heroCardDecoration(
    BuildContext context, {
    Color? accentColor,
    double radius = 16,
  }) {
    final dark = isDark(context);
    final accent = accentColor ?? AppColors.indigo500;
    return BoxDecoration(
      gradient: LinearGradient(
        colors: dark
            ? [AppColors.slate900, accent.withValues(alpha: 0.25)]
            : [Colors.white, accent.withValues(alpha: 0.08)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(radius.r),
      border: Border.all(
        color: accent.withValues(alpha: dark ? 0.4 : 0.3),
        width: 1.5,
      ),
      boxShadow: dark
          ? const []
          : [
              BoxShadow(
                color: accent.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  static BoxDecoration optionDecoration(
    BuildContext context, {
    required bool isSelected,
    required bool isChecked,
    required bool isCorrectOption,
    double radius = 12,
  }) {
    final dark = isDark(context);
    Color borderColor = dark ? AppColors.slate700 : AppColors.slate200;
    Color backgroundColor = dark ? AppColors.slate900 : Colors.white;

    if (isChecked) {
      if (isCorrectOption) {
        borderColor = AppColors.emerald500;
        backgroundColor = AppColors.emerald500.withValues(
          alpha: dark ? 0.15 : 0.1,
        );
      } else if (isSelected) {
        borderColor = AppColors.rose500;
        backgroundColor = AppColors.rose500.withValues(
          alpha: dark ? 0.15 : 0.1,
        );
      }
    } else if (isSelected) {
      borderColor = AppColors.indigo500;
      backgroundColor = AppColors.indigo500.withValues(
        alpha: dark ? 0.18 : 0.08,
      );
    }

    return BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(radius.r),
      border: Border.all(
        color: borderColor,
        width: isSelected || (isChecked && isCorrectOption) ? 1.5 : 1,
      ),
    );
  }

  /// Renders the on-demand Practice hint banner when toggled from [PracticePhaseScaffold].
  static Widget buildHintBanner(BuildContext context, String hint) {
    if (hint.trim().isEmpty) return const SizedBox.shrink();
    final dark = isDark(context);
    return ElitePracticeHintBanner(
      hint: hint,
      decoration: BoxDecoration(
        color: AppColors.amber400.withValues(alpha: dark ? 0.12 : 0.14),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.amber500.withValues(alpha: 0.4)),
      ),
      iconColor: accentInk(context, AppColors.amber400, AppColors.amber600),
      textStyle: TextStyle(
        fontSize: 12.sp,
        color: primaryInk(context),
        height: 1.4,
        fontStyle: FontStyle.italic,
      ),
    );
  }

  /// Renders the shared inline native-language translation bar safely.
  static Widget buildTranslateBar(
    BuildContext context, {
    required String text,
    Color? accentColor,
  }) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 10.h),
      child: EliteTranslateBar(
        originalText: text,
        accentColor:
            accentColor ??
            accentInk(context, AppColors.indigo400, AppColors.indigo600),
        label: context.tr('common.translate', fallback: 'Translate'),
        stopAudioOnToggle: false,
      ),
    );
  }
}
