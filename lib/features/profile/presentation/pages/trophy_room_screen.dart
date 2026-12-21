import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';
import 'package:vowl/features/profile/presentation/bloc/trophy_room_cubit.dart';
import 'package:vowl/features/profile/presentation/widgets/next_in_reach_radar.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_badge_grid_card.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_bento_header.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_dossier_sheet.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_filter_bar.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_vault_summary_card.dart';

/// Clean-Slate 2027 Swiss Bento Trophy Room & Achievement Vault (`/trophy-room`) (`<= 175` lines).
class TrophyRoomScreen extends StatelessWidget {
  const TrophyRoomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthBloc>().state.user;
    return BlocProvider(
      create: (_) => TrophyRoomCubit(user?.badges ?? const [], user: user),
      child: const _TrophyRoomView(),
    );
  }
}

class _TrophyRoomView extends StatelessWidget {
  const _TrophyRoomView();

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final cols = width >= 720 ? 4 : (width >= 520 && scale < 1.3 ? 3 : 2);
    final bottomPad = MediaQuery.paddingOf(context).bottom + 24.0;

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, authState) {
        final u = authState.user;
        if (u != null) context.read<TrophyRoomCubit>().updateUser(badges: u.badges, user: u);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<TrophyRoomCubit, TrophyRoomState>(
            builder: (context, state) {
              final nextId = state.nextInReachBadgeId;
              final showRadar = state.nextInReachProgress > 0.0 && nextId != null && !state.allEarnedBadges.contains(nextId);
              final totalSlots = state.filteredEarnedBadges.length + state.filteredLockedBadges.length;
              final rowCount = (totalSlots / cols).ceil();

              return Column(
                children: [
                  TrophyBentoHeader(
                    earnedCount: state.allEarnedBadges.length,
                    totalCount: state.totalPossibleBadges,
                    onHaptic: _haptic,
                  ),
                  Expanded(
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                          sliver: SliverList.list(
                            children: [
                              TrophyVaultSummaryCard(
                                state: state,
                                onClaimFirst: () {
                                  if (state.claimableBadgeIds.isEmpty) return;
                                  final id = state.claimableBadgeIds.first;
                                  TrophyDossierSheet.show(
                                    context: context,
                                    metadata: TrophyMetadata.forId(id),
                                    isEarned: true,
                                    user: state.user,
                                  );
                                },
                              ),
                              if (showRadar) ...[
                                const SizedBox(height: 10),
                                NextInReachRadar(badgeId: nextId, progress: state.nextInReachProgress, user: state.user),
                              ],
                              const SizedBox(height: 10),
                              TrophyFilterBar(state: state),
                              if (state.filteredEarnedBadges.isEmpty && state.activeCategory != 'claimable') ...[
                                const SizedBox(height: 10),
                                VowlBentoCard(
                                  borderRadius: 12,
                                  backgroundColor: tokens.bentoCompartment,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  child: Row(
                                    children: [
                                      Icon(Icons.info_outline_rounded, size: 16, color: tokens.textSecondary),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          state.currentFilter == TrophyFilter.legendary
                                              ? context.tr('profile.no_legendary', fallback: 'No legendary trophies unlocked yet.')
                                              : context.tr('profile.no_trophies', fallback: 'Complete quests to unlock your first trophy!'),
                                          softWrap: true,
                                          style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
                          sliver: SliverList.builder(
                            itemCount: rowCount,
                            itemBuilder: (context, rowIndex) {
                              final start = rowIndex * cols;
                              return Padding(
                                padding: EdgeInsets.only(bottom: rowIndex < rowCount - 1 ? 10 : 0),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (int c = 0; c < cols; c++) ...[
                                        if (c > 0) const SizedBox(width: 10),
                                        if (start + c < totalSlots)
                                          Expanded(
                                            child: _buildSlot(start + c, state),
                                          )
                                        else
                                          const Expanded(child: SizedBox.shrink()),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSlot(int index, TrophyRoomState state) {
    if (index < state.filteredEarnedBadges.length) {
      final id = state.filteredEarnedBadges[index];
      return TrophyBadgeGridCard(key: ValueKey('earned_$id'), badgeId: id, isEarned: true, state: state);
    }
    final id = state.filteredLockedBadges[index - state.filteredEarnedBadges.length];
    return TrophyBadgeGridCard(key: ValueKey('locked_$id'), badgeId: id, isEarned: false, state: state);
  }
}
