import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/daily_completion_bus.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/home/presentation/utils/home_ritual_service.dart';
import 'package:vowl/features/home/presentation/utils/home_vault_state.dart';
import 'package:vowl/features/home/presentation/widgets/home_daily_goal_parts.dart';
import 'package:vowl/features/home/presentation/widgets/home_daily_goal_xp_section.dart';

/// Clean-White Swiss Bento Daily XP Goal & Vault card (`HomeDailyGoalCard`).
class HomeDailyGoalCard extends StatefulWidget {
  final UserEntity user;
  final void Function({required Offset originOffset, required int coins})
  onClaimed;
  final int? globalRank;
  final ({int? nextRank, int? xpToNext})? rankChase;
  final VoidCallback? onLeaderboardReturned;
  final DateTime? nowOverride;

  const HomeDailyGoalCard({
    super.key,
    required this.user,
    required this.onClaimed,
    this.globalRank,
    this.rankChase,
    this.onLeaderboardReturned,
    this.nowOverride,
  });

  @override
  State<HomeDailyGoalCard> createState() => _HomeDailyGoalCardState();
}

class _HomeDailyGoalCardState extends State<HomeDailyGoalCard> {
  final GlobalKey _vaultBarKey = GlobalKey();
  bool _smartFocusDone = false;
  bool _rapidRecallDone = false;
  bool _wordReviewDone = false;
  bool _isClaiming = false;
  bool _isClaimedLocally = false;
  final ValueNotifier<bool> _showReceiptNotifier = ValueNotifier<bool>(false);
  Timer? _receiptHideTimer;
  int? _awardedCoins;
  String? _lastUserId;

  @override
  void initState() {
    super.initState();
    _lastUserId = widget.user.id;
    DailyWordsService.changeNotifier.addListener(_refreshLocalState);
    DailyCompletionBus.notifier.addListener(_refreshLocalState);
    HomeVaultState.claimedLocallyNotifier.addListener(_onClaimFlagSync);
    _refreshLocalState();
  }

  @override
  void didUpdateWidget(covariant HomeDailyGoalCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _receiptHideTimer?.cancel();
      _lastUserId = widget.user.id;
      _isClaimedLocally = false;
      _showReceiptNotifier.value = false;
      _awardedCoins = null;
      HomeVaultState.reset(notify: false);
      _refreshLocalState();
    }
  }

  @override
  void dispose() {
    _receiptHideTimer?.cancel();
    _showReceiptNotifier.dispose();
    if (_isClaiming) HomeVaultState.isClaimingNotifier.value = false;
    DailyWordsService.changeNotifier.removeListener(_refreshLocalState);
    DailyCompletionBus.notifier.removeListener(_refreshLocalState);
    HomeVaultState.claimedLocallyNotifier.removeListener(_onClaimFlagSync);
    super.dispose();
  }

  void _scheduleReceiptAutoHide() {
    _receiptHideTimer?.cancel();
    _receiptHideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _showReceiptNotifier.value) _showReceiptNotifier.value = false;
    });
  }

  void _toggleBonusReceipt() {
    _receiptHideTimer?.cancel();
    final next = !_showReceiptNotifier.value;
    _showReceiptNotifier.value = next;
    if (next) _scheduleReceiptAutoHide();
  }

  void _onClaimFlagSync() {
    if (!mounted) return;
    final claimed = HomeVaultState.isClaimedLocallyFor(widget.user.id);
    if (claimed != _isClaimedLocally) setState(() => _isClaimedLocally = claimed);
  }

  Future<void> _refreshLocalState() async {
    final userId = _lastUserId ?? widget.user.id;
    final flags = await HomeRitualService.loadTodayDrillFlags(userId);
    final claimState = await HomeVaultState.loadTodayClaimState(userId);
    if (!mounted || userId != widget.user.id) return;
    HomeVaultState.syncLoadedClaim(userId, isClaimed: claimState.isClaimed);
    final nextAwarded = claimState.isClaimed
        ? (_awardedCoins ?? claimState.coins)
        : null;
    if (_smartFocusDone == flags.smartFocusDone &&
        _rapidRecallDone == flags.rapidRecallDone &&
        _wordReviewDone == flags.wordReviewDone &&
        _isClaimedLocally == claimState.isClaimed &&
        _awardedCoins == nextAwarded) {
      return;
    }
    if (!claimState.isClaimed && _showReceiptNotifier.value) {
      _receiptHideTimer?.cancel();
      _showReceiptNotifier.value = false;
    }
    setState(() {
      _smartFocusDone = flags.smartFocusDone;
      _rapidRecallDone = flags.rapidRecallDone;
      _wordReviewDone = flags.wordReviewDone;
      _isClaimedLocally = claimState.isClaimed;
      _awardedCoins = nextAwarded;
    });
  }

  Future<void> _onClaimVault(bool isUnlocked) async {
    if (_isClaiming || _isClaimedLocally) return;
    if (isUnlocked) setState(() => _isClaiming = true);
    final awarded = await HomeVaultState.claimDailyVault(
      context: context,
      originContext: _vaultBarKey.currentContext ?? context,
      user: widget.user,
      isUnlocked: isUnlocked,
      isMounted: () => mounted,
      onCoinBurst: widget.onClaimed,
    );
    if (!mounted) return;
    setState(() { _isClaiming = false; if (awarded != null) { _isClaimedLocally = true; _awardedCoins = awarded; } });
    if (awarded != null) { _showReceiptNotifier.value = true; _scheduleReceiptAutoHide(); }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final brandIndigo = isDark ? AppColors.indigo500 : AppColors.indigo600;
    final brandIndigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final freshEmerald = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final freshAmberInk = isDark ? AppColors.amber400 : AppColors.amber600;

    final dailyWordsService = di.sl.isRegistered<DailyWordsService>()
        ? di.sl<DailyWordsService>()
        : null;
    final snap = HomeRitualSnapshot.compute(
      user: widget.user,
      dailyWordsService: dailyWordsService,
      smartFocusDoneToday: _smartFocusDone,
      rapidRecallDoneToday: _rapidRecallDone,
      wordReviewDoneToday: _wordReviewDone,
      now: widget.nowOverride,
    );

    const targetXp = HomeRitualSnapshot.dailyXpTarget;
    final goalReached = snap.todayXp >= targetXp;
    final xpRatio = (snap.todayXp / targetXp).clamp(0.0, 1.0);
    final isDailyRewardAvailable = context.select<EconomyBloc, bool>(
      (bloc) => bloc.state.isDailyRewardAvailable,
    );
    final todayKey = HomeRitualSnapshot.formatDateKey(widget.nowOverride ?? DateTime.now());
    final rewardDate = widget.user.lastDailyRewardDate?.toLocal();
    final isRewardClaimedInUserDoc =
        rewardDate != null && HomeRitualSnapshot.formatDateKey(rewardDate) == todayKey;
    final resolvedAwardedCoins =
        _awardedCoins ??
        HomeVaultState.resolveCoinsFromHistory(widget.user, todayStr: todayKey);
    final isVaultClaimed =
        _isClaimedLocally ||
        HomeVaultState.isClaimedLocallyFor(widget.user.id) ||
        resolvedAwardedCoins != null ||
        isRewardClaimedInUserDoc;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    Widget buildHeader(bool isReceiptOpen) => DailyGoalHeaderBar(
      todayXp: snap.todayXp,
      targetXp: targetXp,
      goalReached: goalReached,
      claimedBonusCoins: isVaultClaimed ? resolvedAwardedCoins : null,
      isBonusReceiptOpen: isReceiptOpen,
      onToggleBonusReceipt: _toggleBonusReceipt,
      statusColor: goalReached ? freshEmerald : brandIndigo,
      xpInkColor: goalReached ? freshEmerald : brandIndigoInk,
      emeraldInk: freshEmerald,
    );

    Widget buildVaultArea(bool isReceiptOpen) {
      final showVaultSection =
          (!isVaultClaimed && isDailyRewardAvailable) ||
          (isVaultClaimed && isReceiptOpen && resolvedAwardedCoins != null);
      final Widget? vaultBar = showVaultSection
          ? KeyedSubtree(
              key: _vaultBarKey,
              child: DailyGoalVaultBar(
                isVaultClaimed: isVaultClaimed,
                isUnlocked: snap.isDailyVaultUnlocked,
                isClaiming: _isClaiming,
                awardedCoins: resolvedAwardedCoins,
                freshEmerald: freshEmerald,
                onClaimTap: () => _onClaimVault(snap.isDailyVaultUnlocked),
              ),
            )
          : null;
      if (reduceMotion) return vaultBar ?? const SizedBox.shrink();
      return AnimatedSize(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeInOutCubic,
        alignment: Alignment.topCenter,
        child: vaultBar ?? const SizedBox(width: double.infinity, height: 0),
      );
    }

    return RepaintBoundary(
      child: VowlBentoCard(
        borderRadius: 16,
        borderColor: tokens.border,
        backgroundColor: tokens.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _showReceiptNotifier,
              builder: (_, isOpen, _) => buildHeader(isOpen),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DailyGoalXpSection(
                    todayXp: snap.todayXp,
                    targetXp: targetXp,
                    goalReached: goalReached,
                    progress: xpRatio,
                    isEveningUrgency: snap.isEveningUrgency,
                    currentStreak: widget.user.currentStreak,
                    hoursLeftToday: snap.hoursLeftToday,
                    barColor: goalReached ? freshEmerald : brandIndigo,
                    indigoInk: brandIndigoInk,
                    emeraldInk: freshEmerald,
                    amberInk: freshAmberInk,
                  ),
                  const SizedBox(height: 8),
                  DailyGoalWeekDots(
                    days: snap.weekDays,
                    primaryColor: brandIndigoInk,
                    successColor: freshEmerald,
                  ),
                ],
              ),
            ),
            DailyGoalWeeklyBar(
              weeklyXp: snap.weeklyXp,
              activeDays: snap.activeWeekDays,
              globalRank: widget.globalRank,
              rankChase: widget.rankChase,
              indigoInk: brandIndigoInk,
              emeraldInk: freshEmerald,
              onLeaderboardReturned: widget.onLeaderboardReturned,
            ),
            if (snap.isStreakShieldVulnerable)
              DailyGoalShieldBar(freshAmberInk: freshAmberInk),
            ValueListenableBuilder<bool>(
              valueListenable: _showReceiptNotifier,
              builder: (_, isOpen, _) => buildVaultArea(isOpen),
            ),
          ],
        ),
      ),
    );
  }
}
