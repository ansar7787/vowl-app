import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// 3-row hairline-divided Swiss Bento compartment for verified passive level perks.
class AdventureLevelPerksSection extends StatelessWidget {
  final UserEntity user;

  const AdventureLevelPerksSection({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;

    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final violetAccent = BadgeConstants.badges.last.accessibleInk(isDark: isDark);

    final perks = [
      (
        level: 50,
        title: context.tr('adventure.perk_streak_protection_title', fallback: 'Auto Streak Shield'),
        desc: user.level >= 50
            ? context.tr('adventure.perk_streak_protection_desc', fallback: 'Protects your streak automatically on missed days')
            : context.tr('adventure.perk_unlocks_at_level', fallback: 'Unlocks at XP Level 50', args: ['50']),
        icon: LucideIcons.shieldCheck,
        accent: emeraldAccent,
        unlocked: user.level >= 50,
        statusOverride: null,
      ),
      (
        level: 100,
        title: context.tr('adventure.perk_coin_multiplier_title', fallback: '2x Quest Coins'),
        desc: user.level >= 100
            ? (user.isPremium
                  ? context.tr('adventure.perk_coin_multiplier_vip_desc', fallback: 'VIP 3x quest coin multiplier is active')
                  : context.tr('adventure.perk_coin_multiplier_desc', fallback: 'Double coin rewards per completed quest'))
            : (user.isPremium
                  ? context.tr('adventure.perk_coin_multiplier_vip_locked', fallback: 'VIP 3x is active now; Lvl 100 unlocks permanent 2x')
                  : context.tr('adventure.perk_unlocks_at_level', fallback: 'Unlocks at XP Level 100', args: ['100'])),
        icon: LucideIcons.coins,
        accent: goldAccent,
        unlocked: user.level >= 100,
        statusOverride: user.isPremium ? context.tr('adventure.perk_status_vip_3x', fallback: 'VIP 3x') : null,
      ),
      (
        level: 200,
        title: context.tr('adventure.perk_scroll_unlock_title', fallback: 'Golden Scroll Access'),
        desc: user.level >= 200
            ? context.tr('adventure.perk_scroll_unlock_desc', fallback: 'Eligible for 1.1x XP Scroll & Grandmaster tier')
            : context.tr('adventure.perk_unlocks_at_level', fallback: 'Unlocks at XP Level 200', args: ['200']),
        icon: LucideIcons.sparkles,
        accent: violetAccent,
        unlocked: user.level >= 200,
        statusOverride: null,
      ),
    ];

    final unlockedCount = perks.where((p) => p.unlocked).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('adventure.level_mastery_perks_header', fallback: 'PASSIVE LEVEL PERKS'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                '$unlockedCount/${perks.length} Unlocked',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        VowlBentoCard(
          padding: EdgeInsets.zero,
          borderRadius: 18,
          child: Column(
            children: [
              for (int i = 0; i < perks.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: tokens.border),
                _PerkRow(
                  level: perks[i].level,
                  userLevel: user.level,
                  title: perks[i].title,
                  description: perks[i].desc,
                  icon: perks[i].icon,
                  accent: perks[i].accent,
                  unlocked: perks[i].unlocked,
                  statusOverride: perks[i].statusOverride,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PerkRow extends StatelessWidget {
  final int level;
  final int userLevel;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final bool unlocked;
  final String? statusOverride;

  const _PerkRow({
    required this.level,
    required this.userLevel,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.unlocked,
    this.statusOverride,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final remaining = (level - userLevel).clamp(0, level);

    final statusLabel = unlocked
        ? (statusOverride ?? context.tr('adventure.perk_status_active', fallback: 'ACTIVE'))
        : (statusOverride ?? '$remaining lvls');
    final statusColor = unlocked ? emeraldAccent : (statusOverride != null ? accent : tokens.textSecondary);
    final statusBg = unlocked
        ? emeraldAccent.withValues(alpha: isDark ? 0.16 : 0.10)
        : (statusOverride != null ? accent.withValues(alpha: isDark ? 0.16 : 0.10) : tokens.bentoCompartment);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: unlocked ? accent.withValues(alpha: isDark ? 0.16 : 0.10) : tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: unlocked ? accent.withValues(alpha: 0.28) : tokens.border),
            ),
            child: Icon(icon, size: 19, color: unlocked ? accent : tokens.textTertiary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: (unlocked || statusOverride != null) ? statusColor.withValues(alpha: 0.28) : tokens.border,
              ),
            ),
            child: Text(
              statusLabel,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: statusColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
