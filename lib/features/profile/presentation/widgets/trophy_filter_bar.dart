import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/profile/presentation/bloc/trophy_room_cubit.dart';

/// Clean Swiss Bento 2-up Standard/Legendary tabs + Wrap category chips (`<= 145` lines).
class TrophyFilterBar extends StatelessWidget {
  final TrophyRoomState state;

  const TrophyFilterBar({super.key, required this.state});

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final isLegendary = state.currentFilter == TrophyFilter.legendary;
    final claimableCount = state.claimableBadgeIds.length;

    final standardEarned = state.allEarnedBadges.where((b) => !TrophyRoomCubit.isLegendary(b)).length;
    final legendaryEarned = state.allEarnedBadges.where(TrophyRoomCubit.isLegendary).length;

    Widget segmentTab({
      required String label,
      required bool active,
      required Color accent,
      required VoidCallback onTap,
    }) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            color: active ? accent : tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? accent : tokens.border),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: active ? Colors.white : tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );

    final categories = <(String, String)>[
      ('all', context.tr('profile.cat_all', fallback: 'All')),
      if (claimableCount > 0)
        ('claimable', '${context.tr('profile.cat_claim', fallback: 'Claim')} ($claimableCount)'),
      ('skills', context.tr('profile.cat_skills', fallback: 'Skills')),
      ('streaks', context.tr('profile.cat_streaks', fallback: 'Streaks')),
      ('milestones', context.tr('profile.cat_milestones', fallback: 'Milestones')),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            segmentTab(
              label: '${context.tr('profile.filter_standard', fallback: 'Standard')} ($standardEarned/40)',
              active: !isLegendary,
              accent: indigoAccent,
              onTap: () { _haptic(); context.read<TrophyRoomCubit>().updateFilter(TrophyFilter.standard); },
            ),
            const SizedBox(width: 8),
            segmentTab(
              label: '${context.tr('profile.filter_legendary', fallback: 'Legendary')} ($legendaryEarned/10)',
              active: isLegendary,
              accent: amberAccent,
              onTap: () { _haptic(); context.read<TrophyRoomCubit>().updateFilter(TrophyFilter.legendary); },
            ),
          ],
        ),
        if (!isLegendary || claimableCount > 0) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final cat in categories)
                InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () { _haptic(); context.read<TrophyRoomCubit>().updateCategory(cat.$1); },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: state.activeCategory == cat.$1 ? tokens.brandTint : tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: state.activeCategory == cat.$1
                            ? (cat.$1 == 'claimable' ? amberAccent : indigoAccent)
                            : tokens.border,
                      ),
                    ),
                    child: Text(
                      cat.$2,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: state.activeCategory == cat.$1
                            ? (cat.$1 == 'claimable' ? amberAccent : indigoAccent)
                            : tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
