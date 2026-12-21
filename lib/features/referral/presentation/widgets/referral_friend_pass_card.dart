import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Clean 3-state Friend Invite Pass + compact 3-step Swiss progress strip.
class ReferralFriendPassCard extends StatelessWidget {
  final bool hasClaimedReferral;
  final String? pendingReferralCode;
  final String? referredBy;
  final VoidCallback onEnterCode;
  final VoidCallback onPlayLevelOne;

  const ReferralFriendPassCard({
    super.key,
    required this.hasClaimedReferral,
    this.pendingReferralCode,
    this.referredBy,
    required this.onEnterCode,
    required this.onPlayLevelOne,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent =
        context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackRow = MediaQuery.sizeOf(context).width < 340 || textScale >= 1.35;
    final steps = [
      const _StepItem(number: '1', label: 'Share link'),
      const _StepItem(number: '2', label: 'Beats Level 1'),
      const _StepItem(number: '3', label: 'Both rewarded'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFriendPassBento(tokens, textTheme, brandAccent, stackRow),
        const SizedBox(height: 12),
        VowlBentoCard(
          borderRadius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HOW IT WORKS',
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: tokens.textTertiary,
                ),
              ),
              const SizedBox(height: 10),
              if (stackRow)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    steps[0],
                    const SizedBox(height: 8),
                    steps[1],
                    const SizedBox(height: 8),
                    steps[2],
                  ],
                )
              else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: steps[0]),
                      const SizedBox(width: 8),
                      Expanded(child: steps[1]),
                      const SizedBox(width: 8),
                      Expanded(child: steps[2]),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFriendPassBento(
    AppColorTokens tokens,
    TextTheme textTheme,
    Color brandAccent,
    bool stackRow,
  ) {
    final pendingCode = pendingReferralCode?.trim().toUpperCase();
    final isPending = !hasClaimedReferral && (pendingCode?.isNotEmpty ?? false);

    if (hasClaimedReferral) {
      return VowlBentoCard(
        borderRadius: 16,
        backgroundColor: tokens.successContainer,
        borderColor: tokens.success.withValues(alpha: 0.35),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(LucideIcons.checkCircle2, size: 18, color: tokens.success),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Invited via ${referredBy ?? 'Ambassador'} · +100 Coins & VIP unlocked',
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (isPending) {
      return _PassActionCard(
        backgroundColor: tokens.warningContainer,
        borderColor: tokens.warning.withValues(alpha: 0.40),
        leading: Icon(LucideIcons.clock, size: 18, color: tokens.warning),
        title: 'Pass saved: $pendingCode',
        subtitle: 'Complete Level 1 to unlock +100 Coins & 1d VIP.',
        stackRow: stackRow,
        action: VowlBentoButton(
          label: 'Play Level 1',
          minHeight: 40,
          expandWidth: stackRow,
          backgroundColor: tokens.warning,
          foregroundColor: tokens.onWarning,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          onTap: onPlayLevelOne,
        ),
      );
    }

    return _PassActionCard(
      onTap: onEnterCode,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tokens.brandTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(LucideIcons.ticket, size: 17, color: brandAccent),
      ),
      title: 'Got a friend\'s invite code?',
      subtitle: 'Redeem for +100 Bonus Coins & 1d VIP',
      stackRow: stackRow,
      action: VowlBentoButton(
        label: 'Redeem',
        minHeight: 40,
        expandWidth: stackRow,
        backgroundColor: tokens.bentoCompartment,
        foregroundColor: brandAccent,
        borderColor: brandAccent.withValues(alpha: 0.35),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        onTap: onEnterCode,
      ),
    );
  }
}

class _PassActionCard extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final Widget action;
  final bool stackRow;
  final Color? backgroundColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  const _PassActionCard({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.stackRow,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return VowlBentoCard(
      onTap: onTap,
      borderRadius: 16,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              leading,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      softWrap: true,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, softWrap: true, style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary)),
                  ],
                ),
              ),
              if (!stackRow) ...[const SizedBox(width: 10), action],
            ],
          ),
          if (stackRow) ...[const SizedBox(height: 10), action],
        ],
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  final String number;
  final String label;

  const _StepItem({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.brandTint,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: brandAccent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
