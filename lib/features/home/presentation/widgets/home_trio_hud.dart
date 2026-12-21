import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Compact Command HUD capsule showing Coins (`coinsKey` -> `/coins-details`)
/// and Translate (`-> /translate`). Streak lives alongside Buddy in the Hero stage.
class HomeTrioHudCapsule extends StatelessWidget {
  final UserEntity user;
  final Key? coinsKey;
  final VoidCallback onHaptic;
  final bool showTranslateLabel;

  const HomeTrioHudCapsule({
    super.key,
    required this.user,
    required this.onHaptic,
    this.coinsKey,
    this.showTranslateLabel = false,
  });

  /// Floors large balances cleanly so a `1,296` balance displays `1.29k`
  /// (never rounded up to `1.3k` where users expect `1,300` available coins).
  static String formatCompactCount(int n) {
    if (n < 0) return '0';
    if (n < 1000) return n.toString();
    if (n < 10000) {
      final floored = n ~/ 10;
      final whole = floored ~/ 100;
      final dec = floored % 100;
      if (dec == 0) return '${whole}k';
      if (dec % 10 == 0) return '$whole.${dec ~/ 10}k';
      return '$whole.${dec.toString().padLeft(2, '0')}k';
    }
    if (n < 100000) {
      final floored = n ~/ 100;
      final whole = floored ~/ 10;
      final dec = floored % 10;
      return dec == 0 ? '${whole}k' : '$whole.${dec}k';
    }
    return '${n ~/ 1000}k';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final goldTextColor = tokens.textPrimary;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final width = MediaQuery.sizeOf(context).width;
    final showLabel =
        (width >= 900 && scale <= 1.25) ||
        (showTranslateLabel && width >= 355 && scale <= 1.15);

    final labelStyle = textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w800,
      color: tokens.textPrimary,
      height: 1.1,
    );

    return Semantics(
      container: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: tokens.border, width: 1.0),
        ),
        child: Material(
          color: Colors.transparent,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                button: true,
                label: context.tr(
                  'home.coins_label',
                  fallback: 'Available Coins: {0}',
                  args: [user.coins.toString()],
                ),
                child: InkWell(
                  key: coinsKey,
                  borderRadius: BorderRadius.circular(9),
                  onTap: () {
                    onHaptic();
                    context.push(AppRouter.questCoinsRoute);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const VowlCoinIcon(size: 15),
                        const SizedBox(width: 4),
                        AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 300),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Text(
                            formatCompactCount(user.coins),
                            key: ValueKey<int>(user.coins),
                            style: labelStyle?.copyWith(color: goldTextColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(width: 1, height: 14, color: tokens.divider),
              Semantics(
                button: true,
                excludeSemantics: true,
                label: context.tr(
                  'home.translation_title',
                  fallback: 'Translate',
                ),
                hint: context.tr(
                  'home.tools_translate_tip',
                  fallback: 'Offline translation for 50+ languages',
                ),
                child: Tooltip(
                  message: context.tr(
                    'home.translation_title',
                    fallback: 'Translate',
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () {
                      onHaptic();
                      context.push(AppRouter.translateRoute);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.translate_rounded,
                            size: 15,
                            color: emeraldAccent,
                          ),
                          if (showLabel) ...[
                            const SizedBox(width: 4),
                            Text(
                              context.tr(
                                'home.translation_title',
                                fallback: 'Translate',
                              ),
                              style: labelStyle,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
