import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';

/// Adventure store section presenting uniform full-width Power-Up cards.
class AdventureStoreSection extends StatelessWidget {
  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Creates an [AdventureStoreSection] for [user].
  const AdventureStoreSection({super.key, required this.user});

  static Color _resolveButtonFill(Color accent) {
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

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    final maxShields = UserGameConstants.kMaxStreakShields;
    final hasMaxShields = user.streakFreezes >= maxShields;

    final offers = [
      {
        'title': context.tr(
          'adventure.streak_shield',
          fallback: 'Streak Shield',
        ),
        'desc': user.streakFreezes > 0 && !hasMaxShields
            ? '${user.streakFreezes}/$maxShields held · Add +1 Shield'
            : context.tr(
                'adventure.streak_shield_desc',
                fallback: 'Protects progress (+1 Freeze)',
              ),
        'cost': UserGameConstants.kStreakShieldCost,
        'icon': Icons.shield_rounded,
        'color': AppColors.emerald500,
        'type': 'shield',
        'active': hasMaxShields,
        'activeText':
            'MAX (${user.streakFreezes}/$maxShields) ${context.tr('adventure.active', fallback: 'ACTIVE')}',
      },
      {
        'title': context.tr('adventure.double_xp', fallback: 'Double XP'),
        'desc': context.tr(
          'adventure.double_xp_desc',
          fallback: '2x Multiplier (24hr active)',
        ),
        'cost': UserGameConstants.kDoubleXpCost,
        'icon': Icons.bolt_rounded,
        'color': IllustrationColors.brightBlue,
        'type': 'warp',
        'active': user.isDoubleXPActive,
        'activeText':
            '2X ${context.tr('adventure.active', fallback: 'ACTIVE')}',
      },
      {
        'title': context.tr(
          'adventure.golden_scroll',
          fallback: 'Golden Scroll',
        ),
        'desc': context.tr(
          'adventure.golden_scroll_desc',
          fallback: 'Permanent 1.1x XP boost',
        ),
        'cost': 2000,
        'icon': Icons.auto_awesome,
        'color': AppColors.violet500,
        'type': 'scroll',
        'locked': user.level < 200 || !user.isPremium,
        'active': user.hasPermanentXPBoost,
        'activeText': context.tr('adventure.owned', fallback: 'OWNED'),
      },
    ];

    return BlocBuilder<ProgressionBloc, ProgressionState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Section header with coin balance ──
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(
                            'adventure.store_title',
                            fallback: 'POWER-UPS',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w900,
                            color: tokens.textSecondary,
                            letterSpacing: 1.5,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          context.tr(
                            'adventure.store_subtitle',
                            fallback: 'Boost your progress',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w500,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.r,
                      vertical: 6.r,
                    ),
                    decoration: BoxDecoration(
                      color: cardSurface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: isMidnight
                            ? Colors.white.withValues(alpha: 0.12)
                            : tokens.borderSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        VowlCoinIcon(size: 15.r),
                        SizedBox(width: 5.r),
                        Text(
                          NumberFormat('#,###').format(user.coins),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w900,
                            color: isDark
                                ? AppColors.goldLight
                                : AppColors.goldInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),

            // ── Store items (Uniform full-width cards, zero text truncation) ──
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: _UniformHeightColumn(
                spacing: 10.h,
                children: [
                  for (final item in offers)
                    Builder(
                      builder: (context) {
                        final isLocked = item['locked'] as bool? ?? false;
                        final isCurrentlyActive = item['active'] == true;
                        final isProcessing =
                            state.isLoading &&
                            state.lastPurchaseType == item['type'];
                        final accentColor = item['color'] as Color;
                        final readableAccent =
                            (!isDark && accentColor == AppColors.emerald500)
                            ? AppColors.emerald600
                            : accentColor;

                        final Color statusColor;
                        final Color statusBg;
                        final String statusText;
                        if (isLocked) {
                          statusColor = isDark
                              ? const Color(0xFFFB7185)
                              : const Color(0xFFBE123C);
                          statusBg = statusColor.withValues(
                            alpha: isDark ? 0.16 : 0.10,
                          );
                          statusText = context.tr(
                            'adventure.locked_premium_200',
                            fallback: 'Premium + Lvl 200',
                          );
                        } else if (isCurrentlyActive) {
                          statusColor = isDark
                              ? AppColors.amber400
                              : AppColors.goldInk;
                          statusBg = AppColors.amber500.withValues(
                            alpha: isDark ? 0.18 : 0.12,
                          );
                          statusText =
                              item['activeText'] as String? ??
                              context.tr(
                                'adventure.item_active',
                                fallback: 'ITEM ACTIVE',
                              );
                        } else {
                          statusColor = isDark
                              ? AppColors.emerald400
                              : const Color(0xFF047857);
                          statusBg = AppColors.emerald500.withValues(
                            alpha: isDark ? 0.16 : 0.10,
                          );
                          statusText = NumberFormat('#,###').format(
                            item['cost'] as int,
                          );
                        }

                        return Semantics(
                          label:
                              '${item['title']}, ${isLocked
                                  ? context.tr('adventure.locked', fallback: 'locked')
                                  : isCurrentlyActive
                                  ? item['activeText']
                                  : '${item['cost']} ${context.tr('adventure.coins_label', fallback: 'Coins')}'}',
                          child: Opacity(
                            opacity: isLocked ? 0.68 : 1.0,
                            child: ScaleButton(
                              onTap: state.isLoading
                                  ? null
                                  : () async {
                                      if (di.sl.isRegistered<HapticService>()) {
                                        di.sl<HapticService>().selection();
                                      }
                                      if (isLocked) {
                                        CustomSnackBar.show(
                                          context: context,
                                          message: context.tr(
                                            'adventure.locked_requirement',
                                            fallback:
                                                'Requires Premium + Level 200',
                                          ),
                                          type: CustomSnackBarType.info,
                                        );
                                        return;
                                      }

                                      if (isCurrentlyActive) {
                                        CustomSnackBar.show(
                                          context: context,
                                          message: item['type'] == 'shield'
                                              ? context.tr(
                                                  'adventure.shield_already_active',
                                                  fallback:
                                                      'Maximum Streak Shields already active!',
                                                )
                                              : context.tr(
                                                  'adventure.boost_already_active',
                                                  fallback:
                                                      'You already have this boost!',
                                                ),
                                          type: CustomSnackBarType.info,
                                        );
                                        return;
                                      }

                                      final confirmed =
                                          await _showPurchaseConfirmation(
                                            context,
                                            title: item['title'] as String,
                                            description: item['desc'] as String,
                                            cost: item['cost'] as int,
                                            currentBalance: user.coins,
                                            icon: item['icon'] as IconData,
                                            color: readableAccent,
                                          );

                                      if (!confirmed || !context.mounted) {
                                        return;
                                      }

                                      if (item['type'] == 'shield') {
                                        context.read<ProgressionBloc>().add(
                                          ProgressionPurchaseStreakFreezeRequested(
                                            item['cost'] as int,
                                          ),
                                        );
                                      } else if (item['type'] == 'warp') {
                                        context.read<ProgressionBloc>().add(
                                          ProgressionActivateDoubleXPRequested(
                                            item['cost'] as int,
                                          ),
                                        );
                                      } else if (item['type'] == 'scroll') {
                                        context.read<ProgressionBloc>().add(
                                          ProgressionPurchasePermanentXPBoostRequested(
                                            item['cost'] as int,
                                          ),
                                        );
                                      }
                                    },
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 12.h,
                                ),
                                decoration: BoxDecoration(
                                  color: cardSurface,
                                  borderRadius: BorderRadius.circular(20.r),
                                  border: Border.all(
                                    color: isMidnight
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : tokens.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 42.r,
                                      height: 42.r,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: readableAccent.withValues(
                                          alpha: 0.12,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: isProcessing
                                          ? SizedBox(
                                              width: 20.r,
                                              height: 20.r,
                                              child: VowlButtonSpinner(
                                                size: 18.r,
                                                color: readableAccent,
                                              ),
                                            )
                                          : Icon(
                                              item['icon'] as IconData,
                                              size: 20.r,
                                              color: readableAccent,
                                            ),
                                    ),
                                    SizedBox(width: 12.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item['title'] as String,
                                                  style: TextStyle(
                                                    fontFamily: 'Outfit',
                                                    fontSize: 13.5.sp,
                                                    fontWeight: FontWeight.w900,
                                                    color: tokens.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 8.w),
                                              ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  maxWidth: 185.w,
                                                ),
                                                child: Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 8.w,
                                                    vertical: 3.5.h,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: statusBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10.r,
                                                        ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (!isLocked &&
                                                          !isCurrentlyActive) ...[
                                                        VowlCoinIcon(
                                                          size: 12.r,
                                                        ),
                                                        SizedBox(width: 4.w),
                                                      ] else if (isLocked) ...[
                                                        Icon(
                                                          Icons.lock_rounded,
                                                          size: 11.r,
                                                          color: statusColor,
                                                        ),
                                                        SizedBox(width: 3.w),
                                                      ],
                                                      Flexible(
                                                        child: Text(
                                                          statusText,
                                                          softWrap: true,
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Outfit',
                                                            fontSize: 10.sp,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: statusColor,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 4.h),
                                          Text(
                                            item['desc'] as String,
                                            softWrap: true,
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 11.sp,
                                              fontWeight: FontWeight.w500,
                                              height: 1.3,
                                              color: tokens.textSecondary,
                                            ),
                                          ),
                                        ],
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
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _showPurchaseConfirmation(
    BuildContext context, {
    required String title,
    required String description,
    required int cost,
    required int currentBalance,
    required IconData icon,
    required Color color,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final tokens = dialogContext.tokens;
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final isMidnight =
            isDark &&
            Theme.of(dialogContext).scaffoldBackgroundColor == Colors.black;
        final dialogSurface = isMidnight
            ? AppColors.midnightSurface
            : (isDark ? AppColors.midnightNavy : Colors.white);
        final canAfford = currentBalance >= cost;
        final buttonFill = _resolveButtonFill(color);

        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: EdgeInsets.all(AppSpacing.cardSpacious),
            decoration: BoxDecoration(
              color: dialogSurface,
              borderRadius: BorderRadius.circular(28.r),
              border: Border.all(
                color: isMidnight
                    ? Colors.white.withValues(alpha: 0.14)
                    : tokens.borderSubtle,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(16.r),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.16 : 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 32.r, color: color),
                ),
                SizedBox(height: 16.r),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                SizedBox(height: 8.r),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                  ),
                ),
                SizedBox(height: 22.r),
                // ── Cost ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    VowlCoinIcon.stack(size: 22.r),
                    SizedBox(width: 6.r),
                    Text(
                      NumberFormat('#,###').format(cost),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w900,
                        color: canAfford
                            ? (isDark ? AppColors.goldLight : AppColors.goldInk)
                            : (isDark
                                  ? const Color(0xFFFB7185)
                                  : const Color(0xFFDC2626)),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4.r),
                Text(
                  dialogContext.tr(
                    'adventure.your_balance',
                    args: [NumberFormat('#,###').format(currentBalance)],
                    fallback:
                        'Balance: ${NumberFormat('#,###').format(currentBalance)}',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
                  ),
                ),
                if (!canAfford) ...[
                  SizedBox(height: 8.r),
                  Text(
                    dialogContext.tr(
                      'adventure.insufficient_coins',
                      fallback: 'Insufficient Vowl Coins!',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFFFB7185)
                          : const Color(0xFFDC2626),
                    ),
                  ),
                ],
                SizedBox(height: 22.r),
                // ── Action buttons ──
                Row(
                  children: [
                    Expanded(
                      child: ScaleButton(
                        onTap: () => Navigator.of(dialogContext).pop(false),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 12.r),
                          decoration: BoxDecoration(
                            color: isMidnight
                                ? Colors.black
                                : tokens.surfaceVariant,
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Center(
                            child: Text(
                              dialogContext.tr(
                                'adventure.cancel',
                                fallback: 'Cancel',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.r),
                    Expanded(
                      child: ScaleButton(
                        onTap: canAfford
                            ? () => Navigator.of(dialogContext).pop(true)
                            : null,
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 12.r),
                          decoration: BoxDecoration(
                            color: canAfford ? buttonFill : tokens.disabled,
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Center(
                            child: Text(
                              dialogContext.tr(
                                'adventure.purchase',
                                fallback: 'Purchase',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w800,
                                color: canAfford
                                    ? Colors.white
                                    : tokens.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return result ?? false;
  }
}

/// Vertical column that gives every child identical width and the tallest
/// child's natural height, preventing truncation or mismatched card heights.
class _UniformHeightColumn extends MultiChildRenderObjectWidget {
  final double spacing;

  const _UniformHeightColumn({
    required this.spacing,
    required super.children,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderUniformHeightColumn(spacing: spacing);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderUniformHeightColumn renderObject,
  ) {
    renderObject.spacing = spacing;
  }
}

class _UniformHeightParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderUniformHeightColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _UniformHeightParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _UniformHeightParentData> {
  double _spacing;

  _RenderUniformHeightColumn({required double spacing}) : _spacing = spacing;

  set spacing(double value) {
    if (_spacing == value) return;
    _spacing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _UniformHeightParentData) {
      child.parentData = _UniformHeightParentData();
    }
  }

  double _resolveWidth(BoxConstraints constraints) {
    if (constraints.hasBoundedWidth) {
      return constraints.maxWidth;
    }
    var maxChildWidth = 0.0;
    var child = firstChild;
    while (child != null) {
      final w = child.getMaxIntrinsicWidth(double.infinity);
      if (w > maxChildWidth) {
        maxChildWidth = w;
      }
      child = childAfter(child);
    }
    return constraints.constrainWidth(maxChildWidth);
  }

  ({double uniformHeight, double totalHeight}) _measure(double maxWidth) {
    var uniformHeight = 0.0;
    var child = firstChild;
    while (child != null) {
      final dry = child.getDryLayout(BoxConstraints.tightFor(width: maxWidth));
      if (dry.height > uniformHeight) {
        uniformHeight = dry.height;
      }
      child = childAfter(child);
    }
    final count = childCount;
    final totalHeight = count == 0
        ? 0.0
        : (uniformHeight * count) + (_spacing * (count - 1));
    return (uniformHeight: uniformHeight, totalHeight: totalHeight);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    var width = 0.0;
    var child = firstChild;
    while (child != null) {
      final w = child.getMinIntrinsicWidth(height);
      if (w > width) width = w;
      child = childAfter(child);
    }
    return width;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    var width = 0.0;
    var child = firstChild;
    while (child != null) {
      final w = child.getMaxIntrinsicWidth(height);
      if (w > width) width = w;
      child = childAfter(child);
    }
    return width;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    if (!width.isFinite) return 0.0;
    return _measure(width).totalHeight;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    return computeMinIntrinsicHeight(width);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = _resolveWidth(constraints);
    final metrics = _measure(width);
    return constraints.constrain(Size(width, metrics.totalHeight));
  }

  @override
  void performLayout() {
    final width = _resolveWidth(constraints);
    final metrics = _measure(width);
    final childConstraints = BoxConstraints.tightFor(
      width: width,
      height: metrics.uniformHeight,
    );

    var y = 0.0;
    var child = firstChild;
    while (child != null) {
      child.layout(childConstraints, parentUsesSize: true);
      (child.parentData! as _UniformHeightParentData).offset = Offset(0, y);
      y += metrics.uniformHeight + _spacing;
      child = childAfter(child);
    }

    size = constraints.constrain(Size(width, metrics.totalHeight));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }
}
