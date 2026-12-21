import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

enum BentoLevelStatus { completed, playable, tollGate, locked }

/// Clean Swiss Bento numeric checkpoint tile inside a 5-level chapter row.
class BentoLevelNodeTile extends StatelessWidget {
  final int levelNumber;
  final int earnedStars;
  final BentoLevelStatus status;
  final Color accent;
  final VoidCallback onTap;

  const BentoLevelNodeTile({
    super.key,
    required this.levelNumber,
    required this.earnedStars,
    required this.status,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final Color bg;
    final Color borderColor;
    final double borderWidth;
    final Color numberColor;

    switch (status) {
      case BentoLevelStatus.playable:
        bg = accent;
        borderColor = accent;
        borderWidth = 1.5;
        numberColor = Colors.white;
      case BentoLevelStatus.completed:
        bg = tokens.surface;
        borderColor = tokens.border;
        borderWidth = 1.0;
        numberColor = tokens.textPrimary;
      case BentoLevelStatus.tollGate:
        bg = tokens.bentoCompartment;
        borderColor = amberAccent;
        borderWidth = 1.5;
        numberColor = amberAccent;
      case BentoLevelStatus.locked:
        bg = tokens.bentoCompartment;
        borderColor = tokens.borderSubtle;
        borderWidth = 1.0;
        numberColor = tokens.textDisabled;
    }

    return Semantics(
      button: true,
      label: context.tr(
        'games.level_label_short',
        args: [levelNumber.toString()],
        fallback: 'Level $levelNumber',
      ),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$levelNumber',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: numberColor,
                    height: 1.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                if (status == BentoLevelStatus.completed)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int s = 1; s <= 3; s++)
                        Icon(
                          Icons.star_rounded,
                          size: 11,
                          color: s <= earnedStars
                              ? amberAccent
                              : tokens.divider,
                        ),
                    ],
                  )
                else if (status == BentoLevelStatus.playable)
                  Icon(
                    Icons.play_arrow_rounded,
                    size: 14,
                    color: Colors.white,
                  )
                else if (status == BentoLevelStatus.tollGate)
                  Icon(
                    Icons.vpn_key_rounded,
                    size: 13,
                    color: amberAccent,
                  )
                else
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 12,
                    color: tokens.textDisabled,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
