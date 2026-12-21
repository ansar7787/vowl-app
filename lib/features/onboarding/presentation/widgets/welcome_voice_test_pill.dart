import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Compact flat Swiss Bento pill button for live pronunciation voice previews,
/// calibrated to match the height and hairline border of companion row badges.
class WelcomeVoiceTestPill extends StatelessWidget {
  final bool isPlaying;
  final String testLabel;
  final String playingLabel;
  final VoidCallback onTap;

  const WelcomeVoiceTestPill({
    super.key,
    required this.isPlaying,
    required this.testLabel,
    required this.playingLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final activeBg = context.isDark ? AppColors.indigo500 : AppColors.indigo600;
    final fg = isPlaying ? Colors.white : indigo;

    return Semantics(
      button: true,
      label: isPlaying ? playingLabel : testLabel,
      child: Material(
        color: isPlaying ? activeBg : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            constraints: const BoxConstraints(minWidth: 66, minHeight: 30),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isPlaying ? activeBg : tokens.border,
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  size: 14,
                  color: fg,
                ),
                const SizedBox(width: 4),
                Text(
                  isPlaying ? playingLabel : testLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
