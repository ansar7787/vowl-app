import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Loss-aversion Vault Guard card shown after `/hatching`:
/// frames unsaved local data at risk (Rose) vs cloud backup protection (Emerald)
/// with 3 visually identical 2-point rows (zero `+` or `•` punctuation).
class SaveProgressVaultCard extends StatelessWidget {
  final String mascotId;
  final String buddyName;
  final String tierLabel;
  final int starterCoins;

  const SaveProgressVaultCard({
    super.key,
    required this.mascotId,
    required this.buddyName,
    required this.tierLabel,
    required this.starterCoins,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final riskRed = tokens.error;

    return VowlBentoCard(
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: riskRed.withValues(alpha: context.isDark ? 0.14 : 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined, size: 16, color: riskRed),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    context
                        .tr(
                          'save_progress.unsaved_badge',
                          fallback: 'PROGRESS UNSAVED ON DEVICE',
                        )
                        .toUpperCase(),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      color: riskRed,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: tokens.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(
              children: [
                BuddyAvatar(
                  buddyKey: mascotId,
                  emotion: 'worried',
                  size: 88,
                ),
                const SizedBox(height: 14),
                Text(
                  context.tr(
                    'save_progress.headline',
                    fallback: "Don't lose $buddyName & your progress",
                    args: [buddyName],
                  ),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'save_progress.subtitle_short',
                    fallback:
                        'Guest progress clears if you uninstall or switch devices.',
                  ),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: tokens.border),
          ColoredBox(
            color: tokens.bentoCompartment,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _VaultStatusRow(
                  leading: Icon(Icons.pets_rounded, size: 18, color: indigo),
                  title: buddyName,
                  point1: _pointLine(context, 'save_progress.buddy_point1', 'Unlocked companion'),
                  point2: _pointLine(context, 'save_progress.buddy_point2', 'Saved on this device only'),
                  statusLabel: context.tr('save_progress.at_risk_tag', fallback: 'At risk'),
                  statusColor: riskRed,
                ),
                Divider(height: 1, thickness: 1, color: tokens.border),
                _VaultStatusRow(
                  leading: Icon(Icons.route_rounded, size: 18, color: indigo),
                  title: tierLabel,
                  point1: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const VowlCoinIcon(size: 14),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          context.tr('save_progress.coins_point', fallback: '$starterCoins Coins', args: ['$starterCoins']),
                          softWrap: true,
                          style: _pointStyle(context).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ),
                    ],
                  ),
                  point2: _pointLine(context, 'save_progress.track_point2', 'Your Day-1 starting track'),
                  statusLabel: context.tr('save_progress.unsaved_tag', fallback: 'Unsaved'),
                  statusColor: riskRed,
                ),
                Divider(height: 1, thickness: 1, color: tokens.border),
                _VaultStatusRow(
                  leading: Icon(Icons.cloud_done_outlined, size: 18, color: emerald),
                  title: context.tr('save_progress.vault_backup_title', fallback: 'Free Cloud Backup'),
                  point1: _pointLine(context, 'save_progress.backup_point1', 'Protects streaks and coins'),
                  point2: _pointLine(context, 'save_progress.backup_point2', 'Play on any phone anytime'),
                  statusLabel: context.tr('save_progress.ready_tag', fallback: 'Ready'),
                  statusColor: emerald,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pointLine(BuildContext context, String key, String fallback) {
    return Text(
      context.tr(key, fallback: fallback),
      softWrap: true,
      style: _pointStyle(context),
    );
  }

  TextStyle _pointStyle(BuildContext context) {
    final tokens = context.tokens;
    return Theme.of(context).textTheme.labelSmall!.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w600,
      height: 1.35,
    );
  }
}

class _VaultStatusRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final Widget point1;
  final Widget point2;
  final String statusLabel;
  final Color statusColor;

  const _VaultStatusRow({
    required this.leading,
    required this.title,
    required this.point1,
    required this.point2,
    required this.statusLabel,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            alignment: Alignment.center,
            child: leading,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                point1,
                const SizedBox(height: 2),
                point2,
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              statusLabel,
              style: textTheme.labelSmall?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
