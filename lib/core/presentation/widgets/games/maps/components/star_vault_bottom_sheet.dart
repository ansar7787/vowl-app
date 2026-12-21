import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/star_vault_actions.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/star_vault_tier_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/reward_limit_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean Swiss Bento Star Vault reward chamber sheet (`<= 260` lines).
class StarVaultBottomSheet extends StatefulWidget {
  static const int chestCount = 100;

  static int chestRequirementAt(int index) {
    if (index < 0) return 15;
    if (index < 10) return 15 + (index * 15);
    return 150 + ((index - 9) * 30);
  }

  /// Darkens bright accents so white labels maintain >= 4.5:1 WCAG contrast.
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
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          StarVaultBottomSheet(gameType: gameType, primaryColor: primaryColor),
    );
  }

  @override
  State<StarVaultBottomSheet> createState() => _StarVaultBottomSheetState();
}

class _StarVaultBottomSheetState extends State<StarVaultBottomSheet> {
  static final List<int> _chestTiers = List.generate(
    StarVaultBottomSheet.chestCount,
    StarVaultBottomSheet.chestRequirementAt,
  );

  bool _isProcessing = false;
  int _remainingClaims = RewardLimitService.maxClaimsPerDay;
  bool _isLoadingLimits = true;
  final ScrollController _chestScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadLimits();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrentTier());
  }

  void _scrollToCurrentTier() {
    if (!mounted || !_chestScrollController.hasClients) return;
    final categoryStars =
        context.read<AuthBloc>().state.user?.starRatings[widget.gameType] ??
        const <String, int>{};
    final claimedTier = categoryStars['claimed_chests'] ?? 0;
    if (claimedTier <= 1) return;
    final targetOffset = ((claimedTier - 1).clamp(
              0,
              StarVaultBottomSheet.chestCount - 1,
            ) *
            142.0)
        .clamp(0.0, _chestScrollController.position.maxScrollExtent);
    if (VowlMotion.shouldReduceMotion(context)) {
      _chestScrollController.jumpTo(targetOffset);
    } else {
      _chestScrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _chestScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadLimits() async {
    try {
      final remaining = await RewardLimitService.getRemainingClaims('stars');
      if (mounted) {
        setState(() {
          _remainingClaims = remaining;
          _isLoadingLimits = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingLimits = false);
    }
  }

  Future<void> _onClaimChest(int tierIndex, int stars, int claimedTier) async {
    if (_isProcessing ||
        tierIndex < 0 ||
        tierIndex >= _chestTiers.length ||
        tierIndex != claimedTier ||
        stars < _chestTiers[tierIndex]) {
      return;
    }
    setState(() => _isProcessing = true);
    await StarVaultActions.claimChest(
      context: context,
      gameType: widget.gameType,
      tierIndex: tierIndex,
    );
    if (mounted) setState(() => _isProcessing = false);
  }

  Future<void> _onWatchAd(bool isPremium) async {
    if (_isProcessing || _isLoadingLimits || isPremium) return;
    if (_remainingClaims <= 0) {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
      StarVaultActions.showErrorDialog(
        context,
        'store.limit_reached_title',
        'DAILY LIMIT REACHED',
        context.tr(
          'store.limit_reached_desc_stars',
          fallback:
              'You have claimed all free bonus stars for today. Come back tomorrow!',
        ),
      );
      return;
    }
    setState(() => _isProcessing = true);
    final updated = await StarVaultActions.watchAdForStars(
      context: context,
      gameType: widget.gameType,
      isPremium: isPremium,
      onComplete: () {
        if (mounted) setState(() => _isProcessing = false);
      },
    );
    if (mounted && updated != null) setState(() => _remainingClaims = updated);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final fillColor = StarVaultBottomSheet.resolveButtonFill(
      widget.primaryColor,
    );

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final user = authState.user;
        final categoryStars = user?.starRatings[widget.gameType] ?? const <String, int>{};
        final claimedTier = categoryStars['claimed_chests'] ?? 0;
        final counts = StarVaultActions.calculateStars(categoryStars);
        final isPremium = user?.isPremium ?? false;
        return Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
          ),
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.paddingOf(context).bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: tokens.divider, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: tokens.border, width: 1.0),
                    ),
                    child: Icon(Icons.inventory_2_rounded, size: 20, color: amberAccent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('store.star_vault_title', fallback: 'Star Vault'), style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary)),
                        Text(
                          context.tr(
                            'store.star_vault_breakdown',
                            args: ['${counts.totalStars}', '${counts.gameplayStars}', '${counts.magicStars}'],
                            fallback: '${counts.totalStars} ★ (${counts.gameplayStars} gameplay · ${counts.magicStars} bonus)',
                          ),
                          softWrap: true,
                          style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700, color: tokens.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 148,
                child: ListView.separated(
                  controller: _chestScrollController,
                  scrollDirection: Axis.horizontal,
                  itemCount: StarVaultBottomSheet.chestCount,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, idx) => StarVaultTierCard(
                    tierIndex: idx,
                    requiredStars: _chestTiers[idx],
                    currentStars: counts.totalStars,
                    isClaimed: idx < claimedTier,
                    isNextTarget: idx == claimedTier,
                    isProcessing: _isProcessing,
                    onClaim: () => _onClaimChest(idx, counts.totalStars, claimedTier),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (!isPremium)
                VowlBentoButton(
                  label: _isLoadingLimits
                      ? '...'
                      : context.tr(
                          'store.watch_ad_2_stars',
                          args: ['$_remainingClaims'],
                          fallback: 'Watch Ad · +2 Bonus Stars ($_remainingClaims left)',
                        ),
                  backgroundColor: fillColor,
                  leadingIcon: Icons.ondemand_video_rounded,
                  onTap: (_isProcessing || _isLoadingLimits) ? null : () => _onWatchAd(isPremium),
                )
              else
                VowlBentoButton(
                  label: context.tr('store.vip_active', fallback: 'VIP Active'),
                  backgroundColor: tokens.bentoCompartment,
                  foregroundColor: tokens.textPrimary,
                  borderColor: tokens.border,
                  onTap: () {
                    Navigator.pop(context);
                    context.push(AppRouter.premiumRoute);
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
