import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Flat Swiss Bento header + live collection switcher (`Buddies` | `Gear`).
class MascotBentoHeader extends StatelessWidget {
  final UserEntity user;
  final int activeTabIndex;
  final HapticService hapticService;
  final ValueChanged<int> onTabChanged;

  const MascotBentoHeader({
    super.key,
    required this.user,
    required this.activeTabIndex,
    required this.hapticService,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final ownedBuddies = user.vowlOwnedMascots
        .where(VowlAssets.mascotMap.containsKey)
        .length;
    final totalBuddies = VowlAssets.mascotMap.length;
    final ownedGear = user.vowlOwnedAccessories
        .where(VowlAssets.hasAccessory)
        .length;
    final totalGear = VowlAssets.accessoryMap.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: context.tr('common.back', fallback: 'Back'),
                child: Material(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      hapticService.selection();
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRouter.homeRoute);
                        }
                      } else {
                        Navigator.of(context).maybePop();
                      }
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: tokens.border, width: 1.0),
                      ),
                      child: Icon(
                        isRtl
                            ? Icons.arrow_forward_ios_rounded
                            : Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.tr('vowl_mascot.title', fallback: 'Vowl Nest'),
                  softWrap: true,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                    letterSpacing: -0.25,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: '${user.coins} Vowl Coins',
                child: Material(
                  color: tokens.rewardContainer,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      hapticService.selection();
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        context.push(AppRouter.questCoinsRoute);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: goldAccent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const VowlCoinIcon(size: 15),
                          const SizedBox(width: 5),
                          Text(
                            NumberFormat.decimalPattern().format(user.coins),
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _StudioTabChip(
                      label:
                          '${context.tr('vowl_mascot.tab_buddies', fallback: 'Buddies')} ($ownedBuddies/$totalBuddies)',
                      isSelected: activeTabIndex == 0,
                      brandAccent: brandAccent,
                      onTap: () {
                        if (activeTabIndex == 0) return;
                        hapticService.selection();
                        onTabChanged(0);
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _StudioTabChip(
                      label:
                          '${context.tr('vowl_mascot.tab_accessories', fallback: 'Gear')} ($ownedGear/$totalGear)',
                      isSelected: activeTabIndex == 1,
                      brandAccent: brandAccent,
                      onTap: () {
                        if (activeTabIndex == 1) return;
                        hapticService.selection();
                        onTabChanged(1);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioTabChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color brandAccent;
  final VoidCallback onTap;

  const _StudioTabChip({
    required this.label,
    required this.isSelected,
    required this.brandAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected ? tokens.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: isSelected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: brandAccent.withValues(alpha: 0.35),
                    ),
                  )
                : null,
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.labelLarge?.copyWith(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? brandAccent : tokens.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
