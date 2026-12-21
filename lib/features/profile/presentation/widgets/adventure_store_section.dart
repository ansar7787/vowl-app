import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_purchase_confirm_dialog.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_xp_boost_row.dart';

/// Hairline-divided XP Multiplier Store & Curriculum Report portal for `/xp-details`.
class AdventureStoreSection extends StatelessWidget {
  final UserEntity user;
  const AdventureStoreSection({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final doubleRem = _remainingLabel(user.doubleXPExpiry);
    final scrollLocked = user.level < 200 || !user.isPremium;
    final topSkill = ProfileRankHelper.resolveTopSkill(user);

    return BlocBuilder<ProgressionBloc, ProgressionState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('adventure.store_title', fallback: 'XP MULTIPLIERS'),
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textSecondary,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  Text(
                    'Stack up to 2.2x',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: indigoAccent,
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
                  AdventureXpBoostRow(
                    title: context.tr('adventure.double_xp', fallback: 'Double XP (24h)'),
                    description: user.isDoubleXPActive
                        ? (doubleRem != null ? 'Active · $doubleRem remaining' : '2x XP currently active')
                        : context.tr('adventure.double_xp_desc', fallback: '2x XP multiplier across all quests'),
                    cost: UserGameConstants.kDoubleXpCost,
                    icon: LucideIcons.zap,
                    accent: indigoAccent,
                    isLocked: false,
                    isActive: user.isDoubleXPActive,
                    isProcessing: state.isLoading && state.lastPurchaseType == 'warp',
                    statusLabel: user.isDoubleXPActive ? (doubleRem ?? 'ACTIVE') : null,
                    activeColor: emeraldAccent,
                    goldAccent: goldAccent,
                    onTap: state.isLoading
                        ? null
                        : () => _handleBuy(
                              context,
                              title: context.tr('adventure.double_xp', fallback: 'Double XP (24h)'),
                              desc: context.tr('adventure.double_xp_desc', fallback: '2x XP multiplier across all quests'),
                              cost: UserGameConstants.kDoubleXpCost,
                              icon: LucideIcons.zap,
                              accent: indigoAccent,
                              locked: false,
                              active: user.isDoubleXPActive,
                              lockReason: null,
                              onDispatch: () => context.read<ProgressionBloc>().add(
                                const ProgressionActivateDoubleXPRequested(UserGameConstants.kDoubleXpCost),
                              ),
                            ),
                  ),
                  Divider(height: 1, thickness: 1, color: tokens.border),
                  AdventureXpBoostRow(
                    title: context.tr('adventure.golden_scroll', fallback: 'Golden Scroll'),
                    description: context.tr(
                      'adventure.golden_scroll_desc',
                      fallback: 'Permanent 1.1x XP boost (stacks to 2.2x)',
                    ),
                    cost: 2000,
                    icon: LucideIcons.sparkles,
                    accent: goldAccent,
                    isLocked: scrollLocked,
                    isActive: user.hasPermanentXPBoost,
                    isProcessing: state.isLoading && state.lastPurchaseType == 'scroll',
                    statusLabel: user.hasPermanentXPBoost
                        ? context.tr('adventure.owned', fallback: 'OWNED')
                        : (scrollLocked ? _resolveScrollLockBadge(user, context) : null),
                    activeColor: emeraldAccent,
                    goldAccent: goldAccent,
                    onTap: state.isLoading
                        ? null
                        : () => _handleBuy(
                              context,
                              title: context.tr('adventure.golden_scroll', fallback: 'Golden Scroll'),
                              desc: context.tr('adventure.golden_scroll_desc', fallback: 'Permanent 1.1x XP boost (stacks to 2.2x)'),
                              cost: 2000,
                              icon: LucideIcons.sparkles,
                              accent: goldAccent,
                              locked: scrollLocked,
                              active: user.hasPermanentXPBoost,
                              lockReason: _resolveScrollLockMessage(user, context),
                              onDispatch: () => context.read<ProgressionBloc>().add(
                                const ProgressionPurchasePermanentXPBoostRequested(2000),
                              ),
                            ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            VowlBentoCard(
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              onTap: () => GoRouter.maybeOf(context)?.push(AppRouter.progressDashboardRoute),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: indigoAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: indigoAccent.withValues(alpha: 0.25)),
                    ),
                    child: Icon(LucideIcons.barChart3, size: 18, color: indigoAccent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('profile.learning_report', fallback: 'Curriculum Report'),
                          softWrap: true,
                          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Top: ${topSkill.label} (${topSkill.percent}%) · ${user.totalLevelsCompleted} levels cleared',
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: 18, color: tokens.textSecondary),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleBuy(
    BuildContext context, {
    required String title,
    required String desc,
    required int cost,
    required IconData icon,
    required Color accent,
    required bool locked,
    required bool active,
    required String? lockReason,
    required VoidCallback onDispatch,
  }) async {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    if (locked) {
      CustomSnackBar.show(context: context, message: lockReason ?? 'Requires VIP + Level 200', type: CustomSnackBarType.info);
      return;
    }
    if (active) {
      CustomSnackBar.show(
        context: context,
        message: context.tr('adventure.boost_already_active', fallback: 'This XP boost is already active!'),
        type: CustomSnackBarType.info,
      );
      return;
    }
    final ok = await showAdventurePurchaseConfirmation(
      context,
      title: title,
      description: desc,
      cost: cost,
      currentBalance: user.coins,
      icon: icon,
      color: accent,
    );
    if (ok && context.mounted) onDispatch();
  }

  String _resolveScrollLockBadge(UserEntity user, BuildContext context) {
    if (!user.isPremium && user.level < 200) return 'VIP · Lvl 200';
    if (user.level < 200) return 'Lvl 200';
    return context.tr('adventure.requires_vip', fallback: 'VIP');
  }

  String _resolveScrollLockMessage(UserEntity user, BuildContext context) {
    if (!user.isPremium && user.level < 200) {
      return context.tr('adventure.locked_requirement', fallback: 'Requires VIP + Level 200');
    }
    if (user.level < 200) return 'Reaching Level 200 unlocks the Golden Scroll.';
    return 'Upgrade to VIP to unlock the Golden Scroll.';
  }

  String? _remainingLabel(DateTime? expiry) {
    if (expiry == null) return null;
    final diff = expiry.difference(DateTime.now());
    if (diff.isNegative) return null;
    if (diff.inHours >= 1) return '${diff.inHours}h';
    return '${diff.inMinutes.clamp(1, 59)}m';
  }
}
