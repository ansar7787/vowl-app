import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/key_shop_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/usecases/purchase_level_unlock.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean Swiss Bento bottom sheet for Toll Gate Golden Key unlocks (`<= 220` lines).
class TollGateBottomSheet {
  const TollGateBottomSheet._();

  static void show({
    required BuildContext context,
    required int level,
    required String gameType,
  }) {
    final isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;
    if (isPremium) return;

    final parentContext = context;
    final maxLevels = CurriculumManifest.getLevels(gameType);
    final int levelsToUnlock = (maxLevels - level + 1).clamp(1, 3);

    final String title;
    final String desc;
    final String successDesc;

    if (levelsToUnlock == 1) {
      title = context.tr(
        'games.unlock_final_level',
        fallback: 'Unlock Final Level',
      );
      desc = context.tr(
        'store.toll_need_key_desc_1',
        args: [maxLevels.toString()],
        fallback: 'Use 1 Golden Key to unlock the final Level $maxLevels.',
      );
      successDesc = context.tr(
        'games.level_unlocked_success_1',
        fallback: 'Final Level Unlocked!',
      );
    } else if (levelsToUnlock == 2) {
      title = context.tr(
        'games.unlock_final_2_levels',
        fallback: 'Unlock Final 2 Levels',
      );
      desc = context.tr(
        'store.toll_need_key_desc_2',
        fallback: 'Use 1 Golden Key to unlock the final 2 levels.',
      );
      successDesc = context.tr(
        'games.level_unlocked_success_2',
        fallback: 'Final 2 Levels Unlocked!',
      );
    } else {
      title = context.tr(
        'games.unlock_level_title',
        fallback: 'Unlock Next 3 Levels',
      );
      desc = context.tr(
        'store.toll_need_key_desc',
        fallback: 'Use 1 Golden Key to unlock the next 3 levels.',
      );
      successDesc = context.tr(
        'games.level_unlocked_success',
        fallback: 'Next 3 Levels Unlocked!',
      );
    }

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final tokens = sheetCtx.tokens;
        final textTheme = Theme.of(sheetCtx).textTheme;
        final isDark = sheetCtx.isDark;
        final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
        final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

        return Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.paddingOf(sheetCtx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: amberAccent, width: 1.25),
                  ),
                  child: Icon(
                    Icons.vpn_key_rounded,
                    size: 28,
                    color: amberAccent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  desc,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (_, authState) {
                    final keys = authState.user?.keys ?? 0;
                    final hasKey = keys >= 1;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VowlBentoButton(
                          label: hasKey
                              ? context.tr(
                                  'store.use_key_unlock',
                                  fallback: 'Use 1 Golden Key ($keys left)',
                                )
                              : context.tr(
                                  'store.get_golden_keys',
                                  fallback: 'Get Golden Keys',
                                ),
                          backgroundColor: hasKey ? amberAccent : indigoAccent,
                          leadingIcon: hasKey
                              ? Icons.vpn_key_rounded
                              : Icons.shopping_bag_rounded,
                          onTap: () => _handleUnlockTap(
                            parentContext: parentContext,
                            sheetCtx: sheetCtx,
                            hasKey: hasKey,
                            gameType: gameType,
                            successDesc: successDesc,
                          ),
                        ),
                        const SizedBox(height: 8),
                        VowlBentoButton(
                          label: context.tr(
                            'store.unlock_unlimited_vip',
                            fallback: 'Go VIP · Unlock All Levels',
                          ),
                          backgroundColor: tokens.bentoCompartment,
                          foregroundColor: tokens.textPrimary,
                          borderColor: tokens.border,
                          onTap: () {
                            Navigator.pop(sheetCtx);
                            parentContext.push(AppRouter.premiumRoute);
                          },
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _handleUnlockTap({
    required BuildContext parentContext,
    required BuildContext sheetCtx,
    required bool hasKey,
    required String gameType,
    required String successDesc,
  }) async {
    if (!hasKey) {
      Navigator.pop(sheetCtx);
      KeyShopBottomSheet.show(
        context: parentContext,
        primaryColor: AppColors.amber600,
      );
      return;
    }

    Navigator.pop(sheetCtx);
    if (!di.sl.isRegistered<PurchaseLevelUnlock>()) return;
    final result = await di.sl<PurchaseLevelUnlock>().call(
      PurchaseLevelUnlockParams(gameType: gameType, cost: 1),
    );
    if (!parentContext.mounted) return;

    result.fold(
      (_) => showDialog<void>(
        context: parentContext,
        builder: (ctx) => ModernGameDialog(
          title: parentContext.tr(
            'toll_gate.unlock_failed_title',
            fallback: 'UNLOCK FAILED',
          ),
          description: parentContext.tr(
            'toll_gate.unlock_failed_desc',
            fallback:
                'Something went wrong and your key was not spent. Please try again.',
          ),
          buttonText: parentContext.tr('common.ok', fallback: 'OK'),
          isSuccess: false,
          onButtonPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
      (_) {
        parentContext.read<AuthBloc>().add(const AuthRefreshUser());
        final reduceMotion = VowlMotion.shouldReduceMotion(parentContext);
        showDialog<void>(
          context: parentContext,
          builder: (ctx) => Material(
            type: MaterialType.transparency,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ModernGameDialog(
                  title: parentContext.tr(
                    'store.gate_unlocked_title',
                    fallback: 'GATE UNLOCKED!',
                  ),
                  description: successDesc,
                  buttonText: parentContext.tr(
                    'store.awesome',
                    fallback: 'AWESOME',
                  ),
                  isSuccess: true,
                  onButtonPressed: () => Navigator.of(ctx).pop(),
                ),
                if (!reduceMotion)
                  const Positioned.fill(
                    child: IgnorePointer(child: GameConfetti()),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
