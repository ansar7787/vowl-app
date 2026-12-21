import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_bento_header.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_hint_packs_sheet.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_ledger_card.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_quick_matrix.dart';
import 'package:vowl/features/profile/presentation/widgets/coin_vault_hero_card.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_shimmer_loading.dart';

/// Clean-Slate 2027 Swiss Bento Quest Coins Treasury & Ledger (`/coins-details`) (`<= 155` lines).
class VowlCoinsScreen extends StatelessWidget {
  const VowlCoinsScreen({super.key});

  void _haptic({bool success = false, bool error = false}) {
    try {
      if (!di.sl.isRegistered<HapticService>()) return;
      final h = di.sl<HapticService>();
      if (success) {
        h.success();
      } else if (error) {
        h.error();
      } else {
        h.selection();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigoAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocListener<EconomyBloc, EconomyState>(
        listenWhen: (prev, curr) =>
            curr.lastPurchaseType == 'hint' &&
            !curr.isLoading &&
            (prev.isLoading ||
                prev.lastPurchaseSuccess != curr.lastPurchaseSuccess ||
                prev.message != curr.message),
        listener: (context, state) {
          if (state.lastPurchaseSuccess == true) {
            _haptic(success: true);
            CustomSnackBar.show(
              context: context,
              message: context.tr(
                'economy.inventory_updated_hints',
                fallback: 'Hints added to your inventory!',
              ),
              type: CustomSnackBarType.success,
            );
          } else if (state.lastPurchaseSuccess == false &&
              state.message != null) {
            _haptic(error: true);
            CustomSnackBar.show(
              context: context,
              message: context.tr(
                state.message!,
                fallback: 'Could not complete hint purchase.',
              ),
              type: CustomSnackBarType.error,
            );
          }
        },
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state.status == AuthStatus.unknown && state.user == null) {
              return const ProfileShimmerLoading();
            }
            final user = state.user;
            if (user == null) return const HomeLoadErrorView();

            final bottomClearance = MediaQuery.paddingOf(context).bottom + 24.0;

            return SafeArea(
              bottom: false,
              child: Column(
                children: [
                  CoinBentoHeader(onHaptic: _haptic),
                  Expanded(
                    child: RefreshIndicator(
                      color: indigoAccent,
                      backgroundColor: tokens.surface,
                      onRefresh: () async {
                        _haptic();
                        context.read<AuthBloc>().add(const AuthReloadUser());
                        await Future<void>.delayed(
                          const Duration(milliseconds: 350),
                        );
                      },
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              12,
                              16,
                              bottomClearance,
                            ),
                            sliver: SliverList.list(
                              children: [
                                CoinVaultHeroCard(
                                  user: user,
                                  onHaptic: _haptic,
                                  onOpenHintPacks: () =>
                                      CoinHintPacksSheet.show(
                                        context: context,
                                        user: user,
                                      ),
                                ),
                                const SizedBox(height: 10),
                                CoinQuickMatrix(
                                  user: user,
                                  onHaptic: _haptic,
                                  onOpenHintPacks: () =>
                                      CoinHintPacksSheet.show(
                                        context: context,
                                        user: user,
                                      ),
                                ),
                                const SizedBox(height: 12),
                                CoinLedgerCard(user: user, onHaptic: _haptic),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
