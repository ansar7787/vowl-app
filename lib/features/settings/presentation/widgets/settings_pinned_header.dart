import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_transition_cover_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialogs.dart';

/// Shared clean pinned hairline header bar for `/settings` and `/about` (`<= 225` lines).
class SettingsPinnedHeaderBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  const SettingsPinnedHeaderBar({
    super.key,
    required this.title,
    required this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Material(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onBack,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Icon(
                      isRtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                      size: 16,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  softWrap: true,
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Native-dp Clean Swiss Bento loading barrier shown while signing out.
class SettingsLoadingBarrier extends StatelessWidget {
  final bool isLoading;
  final Widget child;

  const SettingsLoadingBarrier({super.key, required this.isLoading, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!isLoading) return child;
    final tokens = context.tokens;
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: AbsorbPointer(
            child: ColoredBox(
              color: tokens.scrim,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: VowlTransitionCoverCard(
                      title: context.tr('settings.signing_out_overlay', fallback: 'Signing out...'),
                      statusSteps: [
                        context.tr('auth.step_saving_progress', fallback: 'Saving your progress'),
                        context.tr('auth.step_securing_account', fallback: 'Securing your account'),
                        context.tr('auth.step_clearing_session', fallback: 'Clearing session'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Top account identity & profile-edit Bento compartment shown on `/settings`.
class SettingsAccountSummaryCard extends StatelessWidget {
  final UserEntity user;

  const SettingsAccountSummaryCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final displayName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : context.tr('common.learner', fallback: 'Vowl Learner');

    return VowlBentoCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Row(
        children: [
          UserAvatar(photoUrl: user.photoUrl, size: 48, borderRadius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      displayName,
                      softWrap: true,
                      style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                    ),
                    if (user.isPremium)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: indigo.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: indigo.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          'PRO',
                          style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: indigo),
                        ),
                      ),
                  ],
                ),
                if (user.email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(user.email, softWrap: true, style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () => SettingsDialogs.showEditProfile(context, user),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: tokens.border)),
                child: Text(
                  context.tr('common.edit', fallback: 'Edit'),
                  style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm hairline sign-out bar at bottom of `/settings` when signed in.
class SettingsSignOutBar extends StatelessWidget {
  final VoidCallback onTap;

  const SettingsSignOutBar({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 48,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: tokens.border)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded, size: 18, color: tokens.textPrimary),
              const SizedBox(width: 8),
              Text(
                context.tr('settings.logout', fallback: 'Sign Out'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hairline `38x38dp` bordered header action icon button used in [SettingsPinnedHeaderBar].
class SettingsHeaderActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const SettingsHeaderActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: tokens.border),
            ),
            child: Icon(icon, size: 18, color: tokens.textPrimary),
          ),
        ),
      ),
    );
  }
}
