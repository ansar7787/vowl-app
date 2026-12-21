import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';

/// Hairlined Clean Swiss Bento Account, Invite & Perks Directory (`<= 240` lines).
class ProfileAccountDirectory extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const ProfileAccountDirectory({
    super.key,
    required this.user,
    required this.onHaptic,
  });

  Future<void> _copyInviteCode(BuildContext context, String code) async {
    onHaptic();
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    CustomSnackBar.show(
      context: context,
      message: context.tr(
        'profile.invite_copied',
        args: [code],
        fallback: 'Invite code $code copied!',
      ),
      type: CustomSnackBarType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final rawCode = user.referralCode?.trim() ?? '';
    final activeLang = di.sl.isRegistered<LocaleService>()
        ? di.sl<LocaleService>().currentLocale.languageCode
        : (user.appLocale ?? 'en');
    final localeCode = activeLang.toUpperCase();
    final claimableCount = ProfileRankHelper.countClaimableLevelMilestones(user);
    final inviteSub = rawCode.isNotEmpty
        ? (user.totalReferralsCount > 0
              ? 'Code: $rawCode · ${user.totalReferralsCount} joined'
              : 'Code: $rawCode · +100 Coins & 1d VIP')
        : context.tr(
            'profile.activate_invite_code',
            fallback: 'Open Referral Hub for your invite code',
          );

    return VowlBentoCard(
      borderRadius: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DirectoryRow(
            icon: Icons.card_giftcard_rounded,
            accent: indigoAccent,
            title: context.tr(
              'profile.ambassador_title',
              fallback: 'Invite Friends & Monthly Cup',
            ),
            subtitle: inviteSub,
            trailing: rawCode.isNotEmpty
                ? Semantics(
                    button: true,
                    label: context.tr('common.copy', fallback: 'Copy'),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _copyInviteCode(context, rawCode),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: tokens.border, width: 1),
                        ),
                        child: Text(
                          context.tr('common.copy', fallback: 'Copy'),
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: indigoAccent,
                          ),
                        ),
                      ),
                    ),
                  )
                : null,
            onTap: () {
              onHaptic();
              context.push(AppRouter.referralRoute);
            },
          ),
          Divider(height: 1, thickness: 1, color: tokens.divider),
          _DirectoryRow(
            icon: Icons.workspace_premium_rounded,
            accent: emeraldAccent,
            title: context.tr(
              'profile.current_level_label',
              fallback: 'Adventure Level & Perks',
            ),
            subtitle: claimableCount > 0
                ? 'Level ${user.level} · $claimableCount milestone reward ready'
                : 'Level ${user.level} · Milestones & XP Vault',
            onTap: () {
              onHaptic();
              context.push(AppRouter.levelRoute);
            },
          ),
          Divider(height: 1, thickness: 1, color: tokens.divider),
          _DirectoryRow(
            icon: Icons.verified_rounded,
            accent: amberAccent,
            title: user.isPremium
                ? context.tr('profile.vip_active_title', fallback: 'VIP Membership Active')
                : context.tr('profile.upgrade_vip_title', fallback: 'Vowl Pro Membership'),
            subtitle: user.isPremium
                ? context.tr('profile.vip_active_sub', fallback: 'Manage perks & daily rewards')
                : context.tr('profile.upgrade_vip_sub', fallback: 'All 100 games, zero ads & unlimited hearts'),
            onTap: () {
              onHaptic();
              context.push(AppRouter.premiumRoute);
            },
          ),
          Divider(height: 1, thickness: 1, color: tokens.divider),
          _DirectoryRow(
            icon: Icons.tune_rounded,
            accent: tokens.textSecondary,
            title: context.tr('common.settings', fallback: 'Settings & Preferences'),
            subtitle: '$localeCode · Audio, theme & account',
            onTap: () {
              onHaptic();
              context.push(AppRouter.settingsRoute);
            },
          ),
        ],
      ),
    );
  }
}

class _DirectoryRow extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _DirectoryRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Icon(icon, size: 17, color: accent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      softWrap: true,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: tokens.textDisabled,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
