import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Clean Swiss Bento VIP Pass card shown when the learner already owns Pro (`<= 165` lines).
class PremiumActivePassCard extends StatelessWidget {
  final UserEntity user;
  final bool showExtendPlans;
  final VoidCallback onToggleExtend;
  final VoidCallback onHaptic;

  const PremiumActivePassCard({
    super.key,
    required this.user,
    required this.showExtendPlans,
    required this.onToggleExtend,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final expiry = user.premiumExpiryDate;
    final daysLeft = expiry != null
        ? ((expiry.difference(DateTime.now()).inHours) / 24).ceil()
        : 0;

    final countdownLabel = expiry == null
        ? context.tr('premium.already_premium', fallback: 'Pro Membership Active')
        : (daysLeft > 1
              ? context.tr(
                  'premium.days_remaining',
                  args: ['$daysLeft'],
                  fallback: '$daysLeft Days Remaining',
                )
              : (daysLeft == 1
                    ? context.tr('premium.one_day_remaining', fallback: '1 Day Remaining')
                    : context.tr('premium.expiring_today', fallback: 'Expiring Today')));

    return VowlBentoCard(
      borderRadius: 16,
      borderColor: emeraldAccent,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: emeraldAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(LucideIcons.shieldCheck, color: Colors.white, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'VOWL PRO',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: emeraldAccent),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: emeraldAccent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      context.tr('premium.status_active', fallback: 'ACTIVE'),
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: emeraldAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('premium.already_premium', fallback: 'Pro Membership Active'),
            softWrap: true,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            user.displayName ?? user.email,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  countdownLabel,
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: emeraldAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (expiry != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${context.tr('premium.valid_until', fallback: 'Valid until:')} ${DateFormat.yMMMd().format(expiry.toLocal())}',
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          VowlBentoButton(
            label: context.tr('premium.continue_learning', fallback: 'Continue Learning'),
            leadingIcon: LucideIcons.compass,
            backgroundColor: indigoAccent,
            onTap: () {
              onHaptic();
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRouter.homeRoute);
              }
            },
          ),
          const SizedBox(height: 8),
          VowlBentoButton(
            label: showExtendPlans
                ? context.tr('premium.hide_plans', fallback: 'Hide Plans')
                : context.tr('premium.extend_membership', fallback: 'Extend Membership'),
            leadingIcon: LucideIcons.calendarPlus,
            backgroundColor: tokens.bentoCompartment,
            foregroundColor: tokens.textPrimary,
            borderColor: tokens.border,
            onTap: onToggleExtend,
          ),
        ],
      ),
    );
  }
}
