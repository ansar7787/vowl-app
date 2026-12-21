import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/hint_ad_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_hint_pack_row.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Immutable configuration for a single hint pack option in [VowlHintStoreCard].
class VowlHintPack {
  final String name;
  final String subtitle;
  final int hints;
  final int cost;
  final IconData icon;
  final bool isBest;

  const VowlHintPack({
    required this.name,
    required this.subtitle,
    required this.hints,
    required this.cost,
    required this.icon,
    this.isBest = false,
  });
}

/// Unified matte Playful-Crisp Hint Store shared between `VowlCoinsScreen` and
/// `AdventureLevelScreen`.
class VowlHintStoreCard extends StatelessWidget {
  final UserEntity user;
  final List<VowlHintPack> packs;
  final String title;
  final String? packsHeaderLabel;
  final bool showOwnedPill;
  final bool showQuickHintAd;
  final void Function(int cost, int amount) onPurchaseTap;

  const VowlHintStoreCard({
    super.key,
    required this.user,
    required this.packs,
    required this.title,
    this.packsHeaderLabel,
    this.showOwnedPill = false,
    this.showQuickHintAd = false,
    required this.onPurchaseTap,
  });

  /// Canonical 3-tier hint packs for the Coins Treasury screen (1 / 5 / 10).
  static List<VowlHintPack> coinsPacks(BuildContext context) {
    final perHintUnit = context.tr(
      'economy.coins_per_hint',
      fallback: 'coins/hint',
    );
    String unitSubtitle(int cost, int hints) =>
        '${NumberFormat.decimalPattern().format((cost / hints).round())} $perHintUnit';

    return [
      VowlHintPack(
        name: context.tr('economy.hint_single', fallback: '1 Hint'),
        subtitle: unitSubtitle(200, 1),
        hints: 1,
        cost: 200,
        icon: Icons.lightbulb_outline_rounded,
      ),
      VowlHintPack(
        name: context.tr(
          'economy.hints_amount',
          fallback: '{0} Hints',
          args: ['5'],
        ),
        subtitle: unitSubtitle(750, 5),
        hints: 5,
        cost: 750,
        icon: Icons.lightbulb_rounded,
      ),
      VowlHintPack(
        name: context.tr(
          'economy.hints_amount',
          fallback: '{0} Hints',
          args: ['10'],
        ),
        subtitle: unitSubtitle(1000, 10),
        hints: 10,
        cost: 1000,
        icon: Icons.auto_awesome_rounded,
        isBest: true,
      ),
    ];
  }

  /// Canonical 2-tier hint packs for Adventure Level (5 / 10).
  static List<VowlHintPack> levelPacks(BuildContext context) {
    return [
      VowlHintPack(
        name: context.tr(
          'economy.hints_amount',
          fallback: '5 Hints',
          args: ['5'],
        ),
        subtitle: context.tr(
          'adventure.hint_pack_per_unit',
          fallback: 'Starter Pack · 150 Coins / hint',
        ),
        hints: 5,
        cost: 750,
        icon: Icons.lightbulb_rounded,
      ),
      VowlHintPack(
        name: context.tr(
          'economy.hints_amount',
          fallback: '10 Hints',
          args: ['10'],
        ),
        subtitle: context.tr(
          'adventure.hint_pack_save',
          fallback: 'Save 33% · 100 Coins / hint',
        ),
        hints: 10,
        cost: 1000,
        icon: Icons.auto_awesome_rounded,
        isBest: true,
      ),
    ];
  }

  void _handlePackTap(BuildContext context, VowlHintPack pack) {
    if (user.coins >= pack.cost) {
      onPurchaseTap(pack.cost, pack.hints);
      return;
    }
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      }
    } catch (_) {}
    CustomSnackBar.show(
      context: context,
      message: context.tr(
        'economy.insufficient_coins',
        fallback: 'Not enough coins',
        args: ['${pack.cost}'],
      ),
      type: CustomSnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.lightbulb_rounded,
              color: isDark ? AppColors.goldLight : AppColors.goldSolid,
              size: 18.r,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                title,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: showOwnedPill ? 12.sp : 16.sp,
                  fontWeight: showOwnedPill ? FontWeight.w900 : FontWeight.w700,
                  color: showOwnedPill
                      ? tokens.textSecondary
                      : tokens.textPrimary,
                  letterSpacing: showOwnedPill ? 1.4 : -0.1,
                ),
              ),
            ),
            if (showOwnedPill) ...[
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lightbulb_rounded, size: 14.r, color: goldInk),
                    SizedBox(width: 4.w),
                    Text(
                      '${user.hintCount} ${context.tr('adventure.owned', fallback: 'owned').toLowerCase()}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: 12.h),
        if (showQuickHintAd) ...[
          HintAdCard(
            margin: EdgeInsets.zero,
            title: context.tr('economy.hint_single', fallback: 'Quick Hint'),
            subtitle: context.tr(
              'economy.watch_ad_button',
              fallback: 'Watch Ad for +1 Free Hint',
              args: ['1'],
            ),
          ),
          SizedBox(height: 12.h),
        ],
        VowlTactileCard(
          padding: EdgeInsets.all(16.r),
          borderRadius: 22.r,
          lipThickness: 2.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (packsHeaderLabel != null) ...[
                Text(
                  packsHeaderLabel!,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textSecondary,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 12.h),
              ],
              ...packs.asMap().entries.map((entry) {
                final index = entry.key;
                final pack = entry.value;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == packs.length - 1 ? 0 : 10.h,
                  ),
                  child: VowlHintPackRow(
                    pack: pack,
                    userCoins: user.coins,
                    onTap: () => _handlePackTap(context, pack),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
