import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Compact 2x2 Swiss Bento Perks Grid with `All Perks` expansion (`<= 175` lines).
class ModernFeatureBar extends StatefulWidget {
  const ModernFeatureBar({super.key});

  @override
  State<ModernFeatureBar> createState() => _ModernFeatureBarState();
}

class _ModernFeatureBarState extends State<ModernFeatureBar> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackCols = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    final corePerks = [
      (
        icon: LucideIcons.ban,
        color: emeraldAccent,
        label: context.tr('premium.perk_no_ads', fallback: 'Zero Ads'),
      ),
      (
        icon: LucideIcons.layers,
        color: indigoAccent,
        label: context.tr('premium.perk_all_levels', fallback: '20,000+ Levels'),
      ),
      (
        icon: LucideIcons.mic,
        color: indigoAccent,
        label: context.tr('premium.perk_voice_studio', fallback: 'Pro Voice Studio'),
      ),
      (
        icon: LucideIcons.wifiOff,
        color: amberAccent,
        label: context.tr('premium.perk_offline', fallback: 'Offline Access'),
      ),
    ];

    final extraPerks = [
      context.tr('premium.perk_unlimited_hints', fallback: 'Unlimited Hints & Keys'),
      context.tr('premium.perk_daily_coins', fallback: '+100 Daily VIP Coins'),
      context.tr('premium.perk_unlimited_translate', fallback: 'Unlimited Translate & Word Bank'),
    ];

    Widget tile(({IconData icon, Color color, String label}) item) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Icon(item.icon, size: 15, color: item.color),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              item.label,
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('premium.whats_included', fallback: 'WHAT IS INCLUDED'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textSecondary,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  try {
                    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
                  } catch (_) {}
                  setState(() => _isExpanded = !_isExpanded);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Text(
                    _isExpanded
                        ? context.tr('premium.show_less', fallback: 'Show Less')
                        : context.tr('premium.all_perks', fallback: 'All Perks ›'),
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: indigoAccent,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (stackCols)
            for (int i = 0; i < corePerks.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              tile(corePerks[i]),
            ]
          else ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tile(corePerks[0])),
                  const SizedBox(width: 8),
                  Expanded(child: tile(corePerks[1])),
                ],
              ),
            ),
            const SizedBox(height: 8),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tile(corePerks[2])),
                  const SizedBox(width: 8),
                  Expanded(child: tile(corePerks[3])),
                ],
              ),
            ),
          ],
          if (_isExpanded) ...[
            const SizedBox(height: 10),
            Divider(height: 1, thickness: 1, color: tokens.divider),
            const SizedBox(height: 8),
            for (final line in extraPerks)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, size: 14, color: emeraldAccent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        line,
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
