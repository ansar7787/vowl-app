import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_rewards.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Interactive bottom sheet representing the Star Vault reward chamber.
class StarVaultBottomSheet extends StatefulWidget {
  static const int chestCount = 100;

  static int chestRequirementAt(int index) {
    if (index < 0) return 15;
    if (index < 10) return 15 + (index * 15);
    return 150 + ((index - 9) * 30);
  }

  /// Darkens overly bright/pastel accents so `Colors.white` foregrounds achieve
  /// >= 4.5:1 WCAG AA contrast across all 9 category palettes.
  static Color resolveButtonFill(Color accent) {
    final hsl = HSLColor.fromColor(accent);
    var current = accent;
    var lightness = hsl.lightness;
    while ((1.05 / (current.computeLuminance() + 0.05)) < 4.5 &&
        lightness > 0.14) {
      lightness = (lightness - 0.05).clamp(0.14, 1.0);
      current = hsl
          .withSaturation((hsl.saturation + 0.06).clamp(0.0, 1.0))
          .withLightness(lightness)
          .toColor();
    }
    return current;
  }

  final String gameType;
  final Color primaryColor;

  const StarVaultBottomSheet({
    super.key,
    required this.gameType,
    required this.primaryColor,
  });

  static Future<void> show(
    BuildContext context,
    String gameType,
    Color primaryColor,
  ) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (ctx) =>
          StarVaultBottomSheet(gameType: gameType, primaryColor: primaryColor),
    );
  }

  @override
  State<StarVaultBottomSheet> createState() => _StarVaultBottomSheetState();
}

class _StarVaultBottomSheetState extends State<StarVaultBottomSheet> {
  // Extended chest tiers up to 3000+ stars to account for Ad watches.
  static final List<int> _chestTiers = List.generate(
    StarVaultBottomSheet.chestCount,
    StarVaultBottomSheet.chestRequirementAt,
  );

  bool _isProcessing = false;
  int _remainingClaims = RewardLimitService.maxClaimsPerDay;
  bool _isLoadingLimits = true;
  int _outOfAdsShake = 0;
  ScrollController? _chestScrollController;

  HapticService? get _haptic =>
      di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;

  @override
  void initState() {
    super.initState();
    _loadLimits();
  }

  @override
  void dispose() {
    _chestScrollController?.dispose();
    super.dispose();
  }

  Future<void> _loadLimits() async {
    try {
      final remaining = await RewardLimitService.getRemainingClaims('stars');
      if (!mounted) return;
      setState(() {
        _remainingClaims = remaining;
        _isLoadingLimits = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingLimits = false;
      });
    }
  }

  ScrollController _ensureScrollController(
    int nextTierIndex,
    double viewportWidth,
  ) {
    if (_chestScrollController != null) {
      return _chestScrollController!;
    }
    final tileWidth = 124.w + 14.w;
    final initialOffset =
        (nextTierIndex * tileWidth - viewportWidth / 2 + tileWidth / 2).clamp(
          0.0,
          double.infinity,
        );
    _chestScrollController = ScrollController(
      initialScrollOffset: initialOffset,
    );
    return _chestScrollController!;
  }

  void _scrollToTier(int tierIndex) {
    final controller = _chestScrollController;
    if (controller == null || !controller.hasClients) return;
    final viewportWidth = MediaQuery.sizeOf(context).width - 40.w;
    final tileWidth = 124.w + 14.w;
    final targetOffset =
        (tierIndex * tileWidth - viewportWidth / 2 + tileWidth / 2).clamp(
          0.0,
          controller.position.maxScrollExtent,
        );
    controller.animateTo(
      targetOffset,
      duration: VowlMotion.medium,
      curve: VowlMotion.defaultCurve,
    );
  }

  /// Ensures accent icons/text remain readable against Light vs Dark/Midnight
  /// sheet surfaces.
  static Color _resolveReadableAccent(Color accent, {required bool isDark}) {
    final hsl = HSLColor.fromColor(accent);
    if (isDark) {
      var current = accent;
      var lightness = hsl.lightness;
      while (current.computeLuminance() < 0.22 && lightness < 0.78) {
        lightness = (lightness + 0.05).clamp(0.0, 0.78);
        current = hsl.withLightness(lightness).toColor();
      }
      return current;
    }
    return StarVaultBottomSheet.resolveButtonFill(accent);
  }

  ({int totalStars, int gameplayStars, int magicStars}) _calculateStars(
    Map<String, int> categoryStars,
  ) {
    int gameplayStars = 0;
    final magicStars = categoryStars['magic_stars'] ?? 0;

    categoryStars.forEach((key, value) {
      if (key != 'magic_stars' && key != 'claimed_chests') {
        gameplayStars += value;
      }
    });
    return (
      totalStars: gameplayStars + magicStars,
      gameplayStars: gameplayStars,
      magicStars: magicStars,
    );
  }

  void _showRewardFailedDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => ModernGameDialog(
        title: context.tr(
          'store.reward_failed_title',
          fallback: 'REWARD FAILED',
        ),
        description: context.tr(
          'store.reward_failed_desc',
          fallback:
              "We couldn't grant your reward. Please contact support if this keeps happening.",
        ),
        buttonText: context.tr('common.ok', fallback: 'OK').toUpperCase(),
        isSuccess: false,
        onButtonPressed: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  Future<void> _claimChest(
    int tierIndex,
    int currentStars,
    int currentClaimedTier,
  ) async {
    if (_isProcessing) return;
    if (tierIndex < 0 || tierIndex >= _chestTiers.length) return;
    if (tierIndex != currentClaimedTier) return;
    final requirement = _chestTiers[tierIndex];
    if (currentStars < requirement) return;

    if (!di.sl.isRegistered<UpdateUserRewards>()) {
      _showRewardFailedDialog();
      return;
    }

    _haptic?.selection();
    setState(() => _isProcessing = true);

    final random = math.Random();
    final baseReward = 15 + (tierIndex * 5);
    final variance = 5 + (tierIndex * 2);
    final int coinReward = baseReward + random.nextInt(variance + 1);

    try {
      final result = await di.sl<UpdateUserRewards>().call(
        UpdateUserRewardsParams(
          gameType: widget.gameType,
          level: 1, // Dummy level for vault
          xpIncrease: 0,
          coinIncrease: coinReward,
          claimChestTier: tierIndex + 1,
          isVaultReward: true,
        ),
      );

      if (!mounted) return;
      setState(() => _isProcessing = false);

      if (result.isLeft()) {
        _showRewardFailedDialog();
        return;
      }

      final currencyName = context.tr('store.coins', fallback: 'Coins');
      context.read<AuthBloc>().add(const AuthRefreshUser());
      _haptic?.success();
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playCoinSparkle();
      }

      if (tierIndex + 1 < _chestTiers.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToTier(tierIndex + 1);
        });
      }

      showDialog(
        context: context,
        builder: (ctx) => Material(
          type: MaterialType.transparency,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ModernGameDialog(
                title: context.tr(
                  'store.chest_unlocked_title',
                  fallback: 'CHEST UNLOCKED!',
                ),
                description: context.tr(
                  'store.chest_reward_desc',
                  args: ['$coinReward', currencyName],
                  fallback:
                      'You found +$coinReward $currencyName in the magical chest!',
                ),
                buttonText: context.tr('store.collect', fallback: 'COLLECT'),
                isSuccess: true,
                onButtonPressed: () => Navigator.of(ctx).pop(),
              ),
              const Positioned.fill(
                child: IgnorePointer(child: GameConfetti()),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showRewardFailedDialog();
    }
  }

  Future<void> _watchAdForMagicStars(bool isPremium) async {
    if (_isProcessing || _isLoadingLimits || isPremium) return;
    if (_remainingClaims <= 0) {
      _haptic?.light();
      setState(() => _outOfAdsShake++);
      showDialog(
        context: context,
        builder: (ctx) => ModernGameDialog(
          title: context.tr(
            'store.limit_reached_title',
            fallback: 'DAILY LIMIT REACHED',
          ),
          description: context.tr(
            'store.limit_reached_desc_stars',
            fallback:
                'You have claimed all your free stars for today! Come back tomorrow or visit the Premium Store for unlimited access.',
          ),
          buttonText: context.tr('store.got_it', fallback: 'GOT IT'),
          isSuccess: false,
          onButtonPressed: () => Navigator.of(ctx).pop(),
          customIcon: Icon(
            Icons.lock_clock_rounded,
            color: AppColors.amber600,
            size: 48.sp,
          ),
        ),
      );
      return;
    }

    if (!di.sl.isRegistered<AdService>() ||
        !di.sl.isRegistered<UpdateUserRewards>()) {
      _showRewardFailedDialog();
      return;
    }

    _haptic?.selection();
    setState(() => _isProcessing = true);

    bool rewardEarned = false;

    try {
      di.sl<AdService>().showRewardedAd(
        context: context,
        isPremium: isPremium,
        onUserEarnedReward: (_) {
          rewardEarned = true;
        },
        onDismissed: () async {
          if (!mounted) return;
          if (!rewardEarned) {
            setState(() => _isProcessing = false);
            return;
          }

          try {
            final result = await di.sl<UpdateUserRewards>().call(
              UpdateUserRewardsParams(
                gameType: widget.gameType,
                level: 1,
                xpIncrease: 0,
                coinIncrease: 0,
                addMagicStars: 2,
                isVaultReward: true,
              ),
            );

            if (result.isRight()) {
              await RewardLimitService.incrementClaimCount('stars');
              final nextRemaining = await RewardLimitService.getRemainingClaims(
                'stars',
              );
              if (mounted) {
                _remainingClaims = nextRemaining;
              }
            }

            if (!mounted) return;
            setState(() => _isProcessing = false);

            if (result.isLeft()) {
              _showRewardFailedDialog();
              return;
            }

            context.read<AuthBloc>().add(const AuthRefreshUser());
            _haptic?.success();
            if (di.sl.isRegistered<SoundService>()) {
              di.sl<SoundService>().playCoinSparkle();
            }

            showDialog(
              context: context,
              builder: (ctx) => Material(
                type: MaterialType.transparency,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ModernGameDialog(
                      title: context.tr(
                        'store.magic_stars_earned_title',
                        fallback: 'MAGIC STARS EARNED!',
                      ),
                      description: context.tr(
                        'store.magic_stars_earned_desc',
                        fallback: 'You got +2 Magic Stars for watching the ad!',
                      ),
                      buttonText: context.tr(
                        'store.awesome',
                        fallback: 'AWESOME',
                      ),
                      isSuccess: true,
                      onButtonPressed: () => Navigator.of(ctx).pop(),
                      customIcon: Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.emerald500,
                        size: 48.sp,
                      ),
                    ),
                    const Positioned.fill(
                      child: IgnorePointer(child: GameConfetti()),
                    ),
                  ],
                ),
              ),
            );
          } catch (_) {
            if (!mounted) return;
            setState(() => _isProcessing = false);
            _showRewardFailedDialog();
          }
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showRewardFailedDialog();
    }
  }

  void _showOpenInOrderDialog(int currentClaimedTier) {
    _haptic?.light();
    final requiredStars = _chestTiers[currentClaimedTier];
    showDialog(
      context: context,
      builder: (ctx) => ModernGameDialog(
        title: context.tr(
          'store.open_chests_in_order_title',
          fallback: 'OPEN EARLIER CHEST FIRST',
        ),
        description: context.tr(
          'store.open_chests_in_order_desc',
          args: ['${currentClaimedTier + 1}', '$requiredStars'],
          fallback:
              'Open Chest #${currentClaimedTier + 1} ($requiredStars stars) first so you never miss any coin rewards!',
        ),
        buttonText: context.tr('store.got_it', fallback: 'GOT IT'),
        isSuccess: false,
        onButtonPressed: () {
          Navigator.of(ctx).pop();
          if (mounted) _scrollToTier(currentClaimedTier);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final sheetBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final insetBg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate50);
    final readableAccent = _resolveReadableAccent(
      widget.primaryColor,
      isDark: isDark,
    );
    final buttonFill = StarVaultBottomSheet.resolveButtonFill(
      widget.primaryColor,
    );
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final user = authState.user;
        if (user == null) return const SizedBox.shrink();

        final categoryStars =
            user.starRatings[widget.gameType] ?? const <String, int>{};
        final starsData = _calculateStars(categoryStars);
        final totalStars = starsData.totalStars;
        final gameplayStars = starsData.gameplayStars;
        final magicStars = starsData.magicStars;
        final claimedTier = categoryStars['claimed_chests'] ?? 0;
        final isPremium = user.isPremium;

        final allChestsClaimed = claimedTier >= _chestTiers.length;
        final int nextTierIndex = allChestsClaimed
            ? _chestTiers.length - 1
            : claimedTier;
        final nextRequirement = _chestTiers[nextTierIndex];
        final bool hasReadyChest =
            !allChestsClaimed && totalStars >= nextRequirement;

        final bottomPadding = 24.h + MediaQuery.paddingOf(context).bottom;
        final maxHeight = MediaQuery.sizeOf(context).height * 0.86;
        final viewportWidth = MediaQuery.sizeOf(context).width - 40.w;

        return PopScope(
          canPop: !_isProcessing,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!_isProcessing) Navigator.pop(context);
            },
            child: GestureDetector(
              onTap: () {},
              child: Container(
                constraints: BoxConstraints(maxHeight: maxHeight),
                padding: EdgeInsets.only(bottom: bottomPadding),
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(28.r),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: isMidnight
                          ? Colors.white.withValues(alpha: 0.14)
                          : tokens.borderSubtle,
                      width: 1.0,
                    ),
                  ),
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 12.h),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 40.w,
                              height: 4.h,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300,
                                borderRadius: BorderRadius.circular(2.r),
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Semantics(
                                button: true,
                                label: context.tr(
                                  'common.close',
                                  fallback: 'Close',
                                ),
                                child: ScaleButton(
                                  onTap: _isProcessing
                                      ? null
                                      : () => Navigator.pop(context),
                                  child: Container(
                                    width: 34.r,
                                    height: 34.r,
                                    decoration: BoxDecoration(
                                      color: isMidnight
                                          ? AppColors.midnightSurface
                                          : tokens.surfaceVariant,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: tokens.borderSubtle,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.close_rounded,
                                      color: tokens.textSecondary,
                                      size: 18.r,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 10.h),

                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            hasReadyChest || allChestsClaimed
                                ? Icons.lock_open_rounded
                                : Icons.lock_outline_rounded,
                            color: readableAccent,
                            size: 26.r,
                          ),
                          SizedBox(width: 10.w),
                          Flexible(
                            child: Text(
                              context.tr(
                                'store.vault_title',
                                fallback: 'Star Vault',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 23.sp,
                                fontWeight: FontWeight.w900,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4.h),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24.w),
                        child: Text(
                          context.tr(
                            'store.vault_subtitle',
                            fallback: 'Collect stars to unlock massive rewards!',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.5.sp,
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      SizedBox(height: 18.h),

                      // Summary Pod
                      Container(
                        margin: EdgeInsets.symmetric(horizontal: 20.w),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 16.h,
                        ),
                        decoration: BoxDecoration(
                          color: insetBg,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: readableAccent.withValues(
                              alpha: isDark ? 0.28 : 0.20,
                            ),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    context.tr(
                                      'store.vault_stars',
                                      fallback: 'Vault Stars',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 4.h),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$totalStars',
                                        style: TextStyle(
                                          fontSize: 30.sp,
                                          fontFamily: 'Outfit',
                                          fontWeight: FontWeight.w900,
                                          color: readableAccent,
                                        ),
                                      ),
                                      SizedBox(width: 4.w),
                                      Icon(
                                        Icons.star_rounded,
                                        color: IllustrationColors.premiumGold,
                                        size: 26.r,
                                      ),
                                    ],
                                  ),
                                  if (magicStars > 0) ...[
                                    SizedBox(height: 6.h),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                        vertical: 3.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: readableAccent.withValues(
                                          alpha: isDark ? 0.16 : 0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          10.r,
                                        ),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '$gameplayStars Game + $magicStars Bonus',
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 9.5.sp,
                                            fontWeight: FontWeight.w800,
                                            color: readableAccent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Container(
                              width: 1.0,
                              height: 44.h,
                              color: tokens.divider,
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    allChestsClaimed
                                        ? context.tr(
                                            'store.vault_complete',
                                            fallback: 'Vault Status',
                                          )
                                        : context.tr(
                                            'store.next_chest',
                                            fallback: 'Next Chest',
                                          ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 4.h),
                                  if (allChestsClaimed)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.verified_rounded,
                                          color: AppColors.emerald500,
                                          size: 26.r,
                                        ),
                                        SizedBox(width: 6.w),
                                        Text(
                                          context.tr(
                                            'store.max_vault',
                                            fallback: 'Max',
                                          ),
                                          style: TextStyle(
                                            fontSize: 24.sp,
                                            fontFamily: 'Outfit',
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.emerald500,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$nextRequirement',
                                          style: TextStyle(
                                            fontSize: 30.sp,
                                            fontFamily: 'Outfit',
                                            fontWeight: FontWeight.w900,
                                            color: tokens.textPrimary,
                                          ),
                                        ),
                                        SizedBox(width: 4.w),
                                        Icon(
                                          Icons.star_outline_rounded,
                                          color: tokens.textSecondary,
                                          size: 26.r,
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 16.h),

                      // Progress bar toward next chest
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.tr(
                                    'store.progress_label',
                                    fallback: 'Progress',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                                Text(
                                  allChestsClaimed
                                      ? context.tr(
                                          'store.all_chests_opened',
                                          fallback: 'All chests opened!',
                                        )
                                      : '$totalStars / $nextRequirement',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w800,
                                    color: allChestsClaimed
                                        ? AppColors.emerald500
                                        : readableAccent,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8.h),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8.r),
                              child: SizedBox(
                                height: 10.h,
                                child: LinearProgressIndicator(
                                  value: allChestsClaimed
                                      ? 1.0
                                      : (nextRequirement > 0
                                            ? (totalStars / nextRequirement)
                                                  .clamp(0.0, 1.0)
                                            : 0.0),
                                  backgroundColor: isMidnight
                                      ? Colors.black
                                      : (isDark
                                            ? AppColors.slate900
                                            : AppColors.slate200),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    allChestsClaimed
                                        ? AppColors.emerald500
                                        : readableAccent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // Horizontal chest carousel
                      SizedBox(
                        height: 170.h,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          controller: _ensureScrollController(
                            nextTierIndex,
                            viewportWidth,
                          ),
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          itemCount: _chestTiers.length,
                          itemBuilder: (context, index) {
                            final requirement = _chestTiers[index];
                            final isClaimed = claimedTier > index;
                            final canClaim =
                                !isClaimed &&
                                index == claimedTier &&
                                totalStars >= requirement;
                            final isUnlockedQueued =
                                !isClaimed &&
                                index > claimedTier &&
                                totalStars >= requirement;
                            final isNext =
                                !allChestsClaimed && index == nextTierIndex;

                            final String semanticLabel = isClaimed
                                ? context.tr(
                                    'store.chest_claimed_semantic',
                                    args: ['$requirement'],
                                    fallback:
                                        'Chest requiring $requirement stars, already opened',
                                  )
                                : canClaim
                                ? context.tr(
                                    'store.chest_claimable_semantic',
                                    args: ['$requirement'],
                                    fallback:
                                        'Chest requiring $requirement stars, ready to open',
                                  )
                                : isUnlockedQueued
                                ? context.tr(
                                    'store.chest_queued_semantic',
                                    args: ['$requirement'],
                                    fallback:
                                        'Chest requiring $requirement stars, open previous chests first',
                                  )
                                : context.tr(
                                    'store.chest_locked_semantic',
                                    args: [
                                      '$requirement',
                                      '${math.max(0, requirement - totalStars)}',
                                    ],
                                    fallback:
                                        'Chest requiring $requirement stars, locked, ${math.max(0, requirement - totalStars)} more needed',
                                  );

                            Widget chestIcon = Icon(
                              isClaimed
                                  ? Icons.check_circle_rounded
                                  : canClaim || isUnlockedQueued
                                  ? Icons.redeem_rounded
                                  : Icons.lock_rounded,
                              size: 40.r,
                              color: isClaimed
                                  ? AppColors.emerald500
                                  : canClaim
                                  ? Colors.white
                                  : isUnlockedQueued
                                  ? readableAccent
                                  : tokens.textTertiary,
                            );

                            if (canClaim && !reduceMotion) {
                              chestIcon = chestIcon
                                  .animate(
                                    onPlay: (c) => c.repeat(reverse: true),
                                  )
                                  .scale(
                                    begin: const Offset(1.0, 1.0),
                                    end: const Offset(1.08, 1.08),
                                    duration: 900.ms,
                                  );
                            }

                            return Semantics(
                              button: true,
                              label: semanticLabel,
                              child: ScaleButton(
                                onTap: _isProcessing
                                    ? null
                                    : () {
                                        if (canClaim) {
                                          _claimChest(
                                            index,
                                            totalStars,
                                            claimedTier,
                                          );
                                        } else if (isUnlockedQueued) {
                                          _showOpenInOrderDialog(claimedTier);
                                        } else if (isClaimed) {
                                          _haptic?.light();
                                          showDialog(
                                            context: context,
                                            builder: (ctx) => ModernGameDialog(
                                              title: context.tr(
                                                'store.already_claimed_title',
                                                fallback: 'ALREADY CLAIMED',
                                              ),
                                              description: context.tr(
                                                'store.already_claimed_desc',
                                                fallback:
                                                    'You have already opened this chest!',
                                              ),
                                              buttonText: context.tr(
                                                'store.ok',
                                                fallback: 'OK',
                                              ),
                                              isSuccess: true,
                                              onButtonPressed: () =>
                                                  Navigator.of(ctx).pop(),
                                            ),
                                          );
                                        } else {
                                          _haptic?.light();
                                          final needed =
                                              requirement - totalStars;
                                          showDialog(
                                            context: context,
                                            builder: (ctx) => ModernGameDialog(
                                              title: context.tr(
                                                'store.not_enough_stars_title',
                                                fallback: 'NOT ENOUGH STARS',
                                              ),
                                              description: context.tr(
                                                'store.not_enough_stars_desc',
                                                args: ['$needed'],
                                                fallback:
                                                    'You need $needed more stars to open this chest!',
                                              ),
                                              buttonText: context.tr(
                                                'games.keep_playing',
                                                fallback: 'KEEP PLAYING',
                                              ),
                                              isSuccess: false,
                                              onButtonPressed: () =>
                                                  Navigator.of(ctx).pop(),
                                              customIcon: Icon(
                                                Icons.star_border_rounded,
                                                color: AppColors.amber600,
                                                size: 48.sp,
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                child: Container(
                                  width: 124.w,
                                  margin: EdgeInsets.only(right: 14.w),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 12.h,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: canClaim
                                        ? LinearGradient(
                                            colors: [
                                              buttonFill,
                                              Color.lerp(
                                                buttonFill,
                                                Colors.black,
                                                0.18,
                                              )!,
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          )
                                        : null,
                                    color: canClaim
                                        ? null
                                        : isUnlockedQueued
                                        ? readableAccent.withValues(
                                            alpha: isDark ? 0.14 : 0.08,
                                          )
                                        : insetBg,
                                    borderRadius: BorderRadius.circular(22.r),
                                    border: Border.all(
                                      color: canClaim
                                          ? Colors.white.withValues(alpha: 0.45)
                                          : isClaimed
                                          ? AppColors.emerald500.withValues(
                                              alpha: 0.35,
                                            )
                                          : isUnlockedQueued || isNext
                                          ? readableAccent.withValues(
                                              alpha: 0.55,
                                            )
                                          : tokens.borderSubtle,
                                      width: canClaim ? 1.5 : 1.0,
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        chestIcon,
                                        SizedBox(height: 8.h),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '$requirement',
                                              style: TextStyle(
                                                fontFamily: 'Outfit',
                                                fontWeight: FontWeight.w900,
                                                fontSize: 16.sp,
                                                color: canClaim
                                                    ? Colors.white
                                                    : isClaimed
                                                    ? tokens.textSecondary
                                                    : tokens.textPrimary,
                                              ),
                                            ),
                                            SizedBox(width: 2.w),
                                            Icon(
                                              Icons.star_rounded,
                                              size: 16.r,
                                              color: isClaimed
                                                  ? tokens.textTertiary
                                                  : IllustrationColors
                                                        .premiumGold,
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 8.h),
                                        if (isClaimed)
                                          Text(
                                            context.tr(
                                              'store.chest_opened',
                                              fallback: 'OPENED',
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 10.sp,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.emerald500,
                                            ),
                                          )
                                        else if (canClaim)
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12.w,
                                              vertical: 4.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12.r),
                                            ),
                                            child: Text(
                                              context.tr(
                                                'store.chest_open',
                                                fallback: 'OPEN',
                                              ),
                                              style: TextStyle(
                                                fontFamily: 'Outfit',
                                                fontSize: 10.5.sp,
                                                fontWeight: FontWeight.w900,
                                                color: buttonFill,
                                              ),
                                            ),
                                          )
                                        else if (isUnlockedQueued)
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10.w,
                                              vertical: 3.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: readableAccent.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10.r),
                                            ),
                                            child: Text(
                                              context.tr(
                                                'store.chest_queued',
                                                fallback: 'IN ORDER',
                                              ),
                                              style: TextStyle(
                                                fontFamily: 'Outfit',
                                                fontSize: 9.5.sp,
                                                fontWeight: FontWeight.w800,
                                                color: readableAccent,
                                              ),
                                            ),
                                          )
                                        else
                                          Text(
                                            context.tr(
                                              'store.chest_tier_label',
                                              args: ['${index + 1}'],
                                              fallback: 'TIER ${index + 1}',
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 10.sp,
                                              fontWeight: FontWeight.w700,
                                              color: isNext
                                                  ? readableAccent
                                                  : tokens.textTertiary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      SizedBox(height: 22.h),

                      // Magic Star Ad Button (hidden for premium users or max vault)
                      if (!isPremium &&
                          !allChestsClaimed &&
                          totalStars < nextRequirement) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: ScaleButton(
                            onTap: (_isProcessing || _isLoadingLimits)
                                ? null
                                : () => _watchAdForMagicStars(isPremium),
                            child: ShakeableWrapper(
                              shakeCount: _outOfAdsShake,
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16.w,
                                  vertical: 15.h,
                                ),
                                decoration: BoxDecoration(
                                  gradient:
                                      (!_isProcessing &&
                                          !_isLoadingLimits &&
                                          _remainingClaims > 0)
                                      ? const LinearGradient(
                                          colors: [
                                            Color(0xFF7C3AED),
                                            Color(0xFF6D28D9),
                                          ],
                                        )
                                      : null,
                                  color:
                                      (_isProcessing ||
                                          _isLoadingLimits ||
                                          _remainingClaims <= 0)
                                      ? (_remainingClaims <= 0 &&
                                                !_isProcessing &&
                                                !_isLoadingLimits
                                            ? insetBg
                                            : const Color(0xFF7C3AED))
                                      : null,
                                  borderRadius: BorderRadius.circular(18.r),
                                  border:
                                      (!_isProcessing &&
                                          !_isLoadingLimits &&
                                          _remainingClaims <= 0)
                                      ? Border.all(color: tokens.borderSubtle)
                                      : null,
                                ),
                                child: (_isProcessing || _isLoadingLimits)
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: 22.r,
                                            height: 22.r,
                                            child: const VowlButtonSpinner(
                                              color: Colors.white,
                                            ),
                                          ),
                                          SizedBox(width: 10.w),
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                _isProcessing
                                                    ? context.tr(
                                                        'store.loading_ad',
                                                        fallback:
                                                            'Loading Ad...',
                                                      )
                                                    : context.tr(
                                                        'common.loading',
                                                        fallback: 'Checking...',
                                                      ),
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  fontSize: 15.sp,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : _remainingClaims <= 0
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.lock_clock_rounded,
                                            color: tokens.textSecondary,
                                            size: 20.r,
                                          ),
                                          SizedBox(width: 10.w),
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                context.tr(
                                                  'store.daily_limit_reached',
                                                  fallback:
                                                      'Daily Limit Reached',
                                                ),
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  fontSize: 15.sp,
                                                  fontWeight: FontWeight.w800,
                                                  color: tokens.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.play_circle_filled_rounded,
                                            color: Colors.white,
                                            size: 22.r,
                                          ),
                                          SizedBox(width: 10.w),
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                context.tr(
                                                  'store.watch_ad_magic_stars',
                                                  fallback:
                                                      'Watch Ad for +2 Magic Stars',
                                                ),
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  fontSize: 15.5.sp,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Text(
                            _remainingClaims <= 0
                                ? context.tr(
                                    'store.come_back_tomorrow',
                                    fallback:
                                        'Come back tomorrow for more free stars!',
                                  )
                                : context.tr(
                                    'store.magic_stars_hint',
                                    args: ['$_remainingClaims'],
                                    fallback:
                                        'Magic Stars permanently count towards your total! ($_remainingClaims left today)',
                                  ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
