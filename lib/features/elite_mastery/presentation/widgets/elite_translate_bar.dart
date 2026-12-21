import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/phases/phase_translate_bar.dart';

/// Shared inline native-language translation bar for Elite Mastery Learn,
/// Practice, and Mastery screens (mirroring `VocabularyTranslateBar`).
///
/// Delegates directly to [PhaseTranslateBar].
class EliteTranslateBar extends StatelessWidget {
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

  const EliteTranslateBar({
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
    this.stopAudioOnToggle = true,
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
  Widget build(BuildContext context) {
    if (originalText.trim().isEmpty) return const SizedBox.shrink();
    return PhaseTranslateBar(
      originalText: originalText,
      accentColor: accentColor,
      label: label,
      backToEnglishLabel: backToEnglishLabel,
      showTranslationLabel: showTranslationLabel,
      buttonKey: buttonKey,
      toggleKey: toggleKey,
      translatedBoxKey: translatedBoxKey,
      minTouchTarget: minTouchTarget,
      allowTapBoxToCollapse: allowTapBoxToCollapse,
      preWarmOnTranslate: preWarmOnTranslate,
      stopAudioOnToggle: stopAudioOnToggle,
      buttonPadding: buttonPadding,
      boxPadding: boxPadding,
      bodyFontSize: bodyFontSize,
      bodyLineHeight: bodyLineHeight,
      emeraldColor: emeraldColor,
      lightBodyColor: lightBodyColor,
      labelColor: labelColor,
      toggleRadius: toggleRadius,
      togglePadding: togglePadding,
      toggleDebounceDuration: toggleDebounceDuration,
    );
  }
}
