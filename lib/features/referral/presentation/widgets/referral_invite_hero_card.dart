import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Clean Swiss Bento Hero Invite Card: mutual reward value, selectable invite
/// code/link pod, live VIP status pill, and symmetric 2-up Copy | Share actions.
class ReferralInviteHeroCard extends StatelessWidget {
  final String? referralCode;
  final bool hasActivePremium;
  final DateTime? premiumExpiryDate;
  final bool isCopied;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  const ReferralInviteHeroCard({
    super.key,
    required this.referralCode,
    required this.hasActivePremium,
    this.premiumExpiryDate,
    required this.isCopied,
    required this.onCopy,
    required this.onShare,
  });

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime dt) => '${_months[dt.month - 1]} ${dt.day}';

  void _lightHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final resolvedCode = referralCode?.trim().toUpperCase();
    final hasCode = resolvedCode != null && resolvedCode.isNotEmpty;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackActions =
        MediaQuery.sizeOf(context).width < 340 || textScale >= 1.35;

    final vipChipText = hasActivePremium && premiumExpiryDate != null
        ? 'VIP until ${_formatDate(premiumExpiryDate!)}'
        : '+24h VIP / invite';

    final copyButton = VowlBentoButton(
      label: isCopied ? 'Copied' : 'Copy Code',
      leadingIcon: isCopied ? LucideIcons.check : LucideIcons.copy,
      minHeight: 46,
      backgroundColor:
          isCopied ? tokens.successContainer : tokens.bentoCompartment,
      foregroundColor: isCopied ? tokens.success : tokens.textPrimary,
      borderColor: isCopied ? tokens.success : tokens.border,
      onTap: hasCode
          ? () {
              _lightHaptic();
              onCopy();
            }
          : null,
    );

    final shareButton = VowlBentoButton(
      label: 'Share Card',
      leadingIcon: LucideIcons.share2,
      minHeight: 46,
      backgroundColor: AppColors.indigo600,
      foregroundColor: Colors.white,
      onTap: hasCode
          ? () {
              _lightHaptic();
              onShare();
            }
          : null,
    );

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.brandTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'MUTUAL REWARD',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: brandAccent,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: hasActivePremium
                      ? tokens.rewardContainer
                      : tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hasActivePremium
                        ? goldAccent.withValues(alpha: 0.35)
                        : tokens.borderSubtle,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasActivePremium
                          ? LucideIcons.star
                          : LucideIcons.zap,
                      size: 12,
                      color: hasActivePremium ? goldAccent : brandAccent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      vipChipText,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: hasActivePremium
                            ? tokens.textPrimary
                            : tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '+100 Coins · +1 Day VIP',
            softWrap: true,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Unlocked for both you and your friend once they complete Level 1.',
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Material(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: hasCode
                  ? () {
                      _lightHaptic();
                      onCopy();
                    }
                  : null,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isCopied
                        ? tokens.success.withValues(alpha: 0.45)
                        : tokens.border,
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasCode ? 'YOUR INVITE CODE' : 'PREPARING YOUR CODE',
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: tokens.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasCode ? resolvedCode : 'Generating your code...',
                      softWrap: true,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: hasCode ? 1.4 : 0.0,
                        color: hasCode
                            ? tokens.textPrimary
                            : tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (hasCode) ...[
                      const SizedBox(height: 3),
                      Text(
                        AppUrls.invite(resolvedCode),
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          color: brandAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (stackActions) ...[
            copyButton,
            const SizedBox(height: 8),
            shareButton,
          ] else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: copyButton),
                  const SizedBox(width: 10),
                  Expanded(child: shareButton),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
