import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/home/presentation/widgets/home_action_banner_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_compact_reward_banner.dart';
import 'package:vowl/features/home/presentation/widgets/weekly_league_reward_home_card.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Unified priority banner slot rendered on Home (`<= 1` urgent alert):
/// 1. Weekly League Reward (`WeeklyLeagueRewardHomeCard`)
/// 2. Streak Shield Active / Streak Lost Repair
/// 3. VIP Daily Gift (`user.isVipGiftAvailable`)
/// 4. Offline Ready Mode (`isOffline`)
class HomePriorityBanner extends StatefulWidget {
  final UserEntity user;
  final String? streakProtectionMessage;
  final bool isOffline;
  final void Function({required Offset originOffset, required int coins})?
  onClaimedCoins;

  const HomePriorityBanner({
    super.key,
    required this.user,
    this.streakProtectionMessage,
    this.isOffline = false,
    this.onClaimedCoins,
  });

  @override
  State<HomePriorityBanner> createState() => _HomePriorityBannerState();
}

class _HomePriorityBannerState extends State<HomePriorityBanner> {
  final GlobalKey _vipClaimOriginKey = GlobalKey();
  bool _streakDismissed = false;
  bool _offlineDismissed = false;
  bool _vipClaimPending = false;
  Offset? _pendingVipOrigin;
  Timer? _vipResetTimer;
  StreamSubscription<EconomyState>? _economySub;

  @override
  void didUpdateWidget(covariant HomePriorityBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _vipResetTimer?.cancel();
      _streakDismissed = false;
      _offlineDismissed = false;
      _vipClaimPending = false;
      _pendingVipOrigin = null;
    } else if (oldWidget.user.isVipGiftAvailable &&
        !widget.user.isVipGiftAvailable &&
        _pendingVipOrigin != null) {
      _fireVipCoinBurst(UserGameConstants.kVipDailyGiftReward);
    }
  }

  void _fireVipCoinBurst(int coins) {
    final origin = _pendingVipOrigin;
    _pendingVipOrigin = null;
    if (origin == null) return;
    widget.onClaimedCoins?.call(originOffset: origin, coins: coins);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _economySub ??= _maybeReadEconomyBloc(context)?.stream.listen((ecoState) {
      if (!mounted || !_vipClaimPending) return;
      if (!ecoState.isLoading) {
        _vipResetTimer?.cancel();
        if (ecoState.message == null) {
          _fireVipCoinBurst(UserGameConstants.kVipDailyGiftReward);
        } else {
          _pendingVipOrigin = null;
        }
        setState(() => _vipClaimPending = false);
      }
    });
  }

  @override
  void dispose() {
    _vipResetTimer?.cancel();
    _economySub?.cancel();
    super.dispose();
  }

  void _haptic({required bool selection}) {
    if (!di.sl.isRegistered<HapticService>()) return;
    selection ? di.sl<HapticService>().selection() : di.sl<HapticService>().light();
  }

  EconomyBloc? _maybeReadEconomyBloc(BuildContext context) {
    try { return context.read<EconomyBloc>(); } catch (_) { return null; }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final isDark = context.isDark;
    final freshIndigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final freshEmerald = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final freshRedInk = isDark ? const Color(0xFFF87171) : AppColors.rose700;
    final freshAmberInk = isDark ? AppColors.amber400 : AppColors.amber600;
    final freshGoldInk = freshAmberInk;

    if (WeeklyLeagueRewardHelper.hasUnclaimedReward(user)) return WeeklyLeagueRewardHomeCard(user: user);

    final msg = widget.streakProtectionMessage;
    final hasLostStreak = user.currentStreak == 0 && user.previousStreak > 0;
    final isShielded = msg == 'progression.streak_shield_activated' || msg == 'progression.elite_shield_protected';
    if (!_streakDismissed && (isShielded || hasLostStreak)) {
      if (isShielded) {
        final isEliteAuto = msg == 'progression.elite_shield_protected';
        final shieldSubtitle = isEliteAuto
            ? context.tr('home.elite_shield_saved_subtitle', args: [user.currentStreak.toString()], fallback: 'Your ${user.currentStreak}d streak stayed safe automatically')
            : (user.streakFreezes == 1
                  ? context.tr('home.streak_shield_saved_one', args: [user.currentStreak.toString()], fallback: '${user.currentStreak}d streak kept safe · 1 shield left')
                  : context.tr('home.streak_shield_saved_many', args: [user.currentStreak.toString(), user.streakFreezes.toString()], fallback: '${user.currentStreak}d streak kept safe · ${user.streakFreezes} shields left'));
        return HomeActionBannerCard(
          icon: Icons.shield_rounded,
          accentColor: freshEmerald,
          eyebrow: isEliteAuto ? context.tr('home.elite_shield_eyebrow', fallback: 'LV.50 AUTO-SHIELD') : context.tr('home.streak_shield_eyebrow', fallback: 'STREAK PROTECTED'),
          title: isEliteAuto ? context.tr('home.elite_shield_saved_title', fallback: 'Lv.50 Auto-Shield Active') : context.tr('home.streak_shield_saved_title', fallback: 'Streak Shield Protected You'),
          subtitle: shieldSubtitle,
          ctaLabel: context.tr('home.view_streak_btn', fallback: 'Streak'),
          onTap: () { _haptic(selection: true); context.push(AppRouter.streakRoute); },
          onDismiss: () { _haptic(selection: false); setState(() => _streakDismissed = true); },
        );
      }

      final lostCount = user.previousStreak;
      const repairCost = UserGameConstants.kStreakRepairCost;
      final canAffordRepair = user.coins >= repairCost;
      final vaultPrefix = context.tr('home.vault_prefix', fallback: 'Vault:');
      final ratioLabel = '${user.coins}/$repairCost';
      final suffixLabel = canAffordRepair
          ? context.tr(
              'home.streak_lost_suffix_afford',
              args: ['${lostCount + 1}'],
              fallback: 'to restore ${lostCount + 1}d',
            )
          : context.tr(
              'home.streak_lost_suffix_free',
              fallback: 'or Day 1 free',
            );
      final tokens = context.tokens;
      final subStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
        color: tokens.textSecondary,
        height: 1.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
      final ratioColor = canAffordRepair ? freshEmerald : freshRedInk;
      final subtitlePlain = '$vaultPrefix $ratioLabel $suffixLabel';
      return HomeActionBannerCard(
        icon: Icons.local_fire_department_rounded,
        accentColor: freshAmberInk,
        title: context.tr(
          'home.streak_lost_title',
          args: [lostCount.toString()],
          fallback: 'Restore $lostCount-Day Streak',
        ),
        subtitle: subtitlePlain,
        subtitleContent: Semantics(
          label: subtitlePlain,
          child: Text.rich(
            TextSpan(
              style: subStyle,
              children: [
                TextSpan(text: '$vaultPrefix '),
                const WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: VowlCoinIcon(size: 13),
                  ),
                ),
                TextSpan(
                  text: ratioLabel,
                  style: subStyle?.copyWith(
                    color: ratioColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextSpan(text: ' $suffixLabel'),
              ],
            ),
            softWrap: true,
          ),
        ),
        ctaLabel: canAffordRepair
            ? context.tr(
                'home.streak_repair_short_btn',
                args: [repairCost.toString()],
                fallback: 'Repair · $repairCost',
              )
            : context.tr(
                'home.open_streak_vault_btn',
                fallback: 'Open Streak Vault',
              ),
        onTap: () {
          _haptic(selection: true);
          context.push(AppRouter.streakRoute);
        },
        onDismiss: () {
          _haptic(selection: false);
          setState(() => _streakDismissed = true);
        },
      );
    }

    if (user.isVipGiftAvailable) {
      const vipCoins = UserGameConstants.kVipDailyGiftReward;
      return HomeCompactRewardBanner(
        claimButtonKey: _vipClaimOriginKey,
        badgeIcon: Icons.workspace_premium_rounded,
        badgeColor: freshGoldInk,
        heading: context.tr('home.vip_daily_gift_eyebrow', fallback: 'VIP MEMBER BONUS'),
        headingColor: freshGoldInk,
        coins: vipCoins,
        secondaryIcon: Icons.card_giftcard_rounded,
        secondaryLabel: context.tr('home.vip_daily_gift_tag', fallback: 'Daily Gift'),
        secondaryColor: freshIndigoInk,
        ctaLabel: context.tr('home.claim_btn', fallback: 'Claim'),
        isClaiming: _vipClaimPending,
        onClaim: () {
          if (_vipClaimPending) return;
          _haptic(selection: true);
          final economyBloc = _maybeReadEconomyBloc(context);
          if (economyBloc != null) {
            final box = _vipClaimOriginKey.currentContext?.findRenderObject() as RenderBox?;
            final size = MediaQuery.sizeOf(context);
            _pendingVipOrigin = (box != null && box.hasSize && box.attached)
                ? box.localToGlobal(box.size.center(Offset.zero))
                : Offset(size.width * 0.8, size.height * 0.22);
            _vipResetTimer?.cancel();
            setState(() => _vipClaimPending = true);
            _vipResetTimer = Timer(const Duration(seconds: 8), () {
              if (mounted && _vipClaimPending) {
                _pendingVipOrigin = null;
                setState(() => _vipClaimPending = false);
              }
            });
            economyBloc.add(const EconomyClaimVipGiftRequested());
          } else {
            context.go(AppRouter.profileRoute);
          }
        },
      );
    }

    if (widget.isOffline && !_offlineDismissed) {
      return HomeActionBannerCard(
        icon: Icons.offline_bolt_rounded,
        accentColor: freshIndigoInk,
        eyebrow: context.tr(
          'home.offline_mode_eyebrow',
          fallback: 'OFFLINE READY',
        ),
        title: context.tr(
          'home.offline_mode_title',
          fallback: 'Offline Ready Mode',
        ),
        subtitle: context.tr(
          'home.offline_mode_subtitle',
          fallback: 'Lessons, Word Bank & Practice vs Revo work offline',
        ),
        ctaLabel: context.tr('home.practice_btn', fallback: 'Practice'),
        onTap: () {
          _haptic(selection: true);
          context.go(AppRouter.gamesRoute);
        },
        onDismiss: () {
          _haptic(selection: false);
          setState(() => _offlineDismissed = true);
        },
      );
    }

    return const SizedBox.shrink();
  }
}
