import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Urgent Streak Repair alert card rendered ONLY when streak is broken (`<= 95` lines).
class StreakRepairAlert extends StatelessWidget {
  final UserEntity user;
  final bool isBusy;
  final VoidCallback onRepair;

  const StreakRepairAlert({
    super.key,
    required this.user,
    required this.isBusy,
    required this.onRepair,
  });

  @override
  Widget build(BuildContext context) {
    if (user.currentStreak > 0 || user.previousStreak <= 0) {
      return const SizedBox.shrink();
    }
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final roseAccent = context.isDark
        ? const Color(0xFFFB7185)
        : const Color(0xFFDC2626);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VowlBentoCard(
        borderRadius: 16,
        borderColor: roseAccent,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: roseAccent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_fire_department_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'streak.repair_title',
                          fallback: 'Streak Broken — Restore Now',
                        ),
                        softWrap: true,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: tokens.textPrimary,
                        ),
                      ),
                      Text(
                        context.tr(
                          'streak.repair_restore_prev',
                          args: ['${user.previousStreak}'],
                          fallback:
                              'Recover your ${user.previousStreak}-day flame before it resets.',
                        ),
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            VowlBentoButton(
              label: isBusy
                  ? '...'
                  : 'Restore ${user.previousStreak}d Flame · ${UserGameConstants.kStreakRepairCost} Coins',
              backgroundColor: roseAccent,
              onTap: isBusy ? null : onRepair,
            ),
          ],
        ),
      ),
    );
  }
}
