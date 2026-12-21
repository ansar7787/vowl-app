import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Interactive weekly XP velocity Bento chart (`Mon–Sun`, tap any day bar to inspect).
class AdventureDailyXpChart extends StatefulWidget {
  final Map<String, int> history;
  const AdventureDailyXpChart({super.key, required this.history});

  @override
  State<AdventureDailyXpChart> createState() => _AdventureDailyXpChartState();
}

class _AdventureDailyXpChartState extends State<AdventureDailyXpChart> {
  int? _selectedDayIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final locale = Localizations.localeOf(context).toString();
    final nf = NumberFormat.decimalPattern();

    final now = DateTime.now();
    final todayIndex = (now.weekday - 1).clamp(0, 6);
    final selectedIndex = (_selectedDayIndex ?? todayIndex).clamp(0, 6);
    final startOfWeek = DateTime(now.year, now.month, now.day - todayIndex);

    int maxXp = 100;
    int activeDays = 0;
    int weeklyTotal = 0;
    final days = <({String label, int xp, bool isToday})>[];

    for (int i = 0; i < 7; i++) {
      final date = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day + i);
      final xp = widget.history[DateFormat('yyyy-MM-dd').format(date)] ?? 0;
      if (xp > maxXp) maxXp = xp;
      if (xp > 0) activeDays++;
      weeklyTotal += xp;
      days.add((label: DateFormat.E(locale).format(date), xp: xp, isToday: i == todayIndex));
    }

    final avgPerDay = (weeklyTotal / 7).round();
    final selectedDay = days[selectedIndex];
    final selectedLabel = selectedDay.isToday ? context.tr('adventure.today', fallback: 'Today') : selectedDay.label;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('adventure.daily_xp_history', fallback: 'WEEKLY VELOCITY (MON–SUN)'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                '${nf.format(weeklyTotal)} XP',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: indigoAccent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        VowlBentoCard(
          padding: EdgeInsets.zero,
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: tokens.bentoCompartment,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$activeDays/7 active · ~$avgPerDay/day',
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Text(
                        '$selectedLabel · ${nf.format(selectedDay.xp)} XP',
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: indigoAccent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: tokens.border),
              if (weeklyTotal == 0)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    context.tr(
                      'adventure.chart_empty',
                      fallback: 'Complete a quest or daily drill to start tracking weekly XP.',
                    ),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: tokens.textSecondary),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (int i = 0; i < days.length; i++)
                        Expanded(
                          child: _VelocityBar(
                            label: days[i].label,
                            xp: days[i].xp,
                            maxXp: maxXp,
                            isToday: days[i].isToday,
                            isSelected: i == selectedIndex,
                            indigoAccent: indigoAccent,
                            onTap: () => setState(() => _selectedDayIndex = i),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VelocityBar extends StatelessWidget {
  final String label;
  final int xp;
  final int maxXp;
  final bool isToday;
  final bool isSelected;
  final Color indigoAccent;
  final VoidCallback onTap;

  const _VelocityBar({
    required this.label,
    required this.xp,
    required this.maxXp,
    required this.isToday,
    required this.isSelected,
    required this.indigoAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final factor = xp > 0 ? (xp / maxXp).clamp(0.10, 1.0) : 0.0;
    final barFill = isSelected
        ? indigoAccent
        : (isToday
              ? indigoAccent.withValues(alpha: 0.72)
              : AppColors.indigo500.withValues(alpha: context.isDark ? 0.42 : 0.35));

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label: $xp XP',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 16,
                child: Center(
                  child: Text(
                    xp > 0 ? '$xp' : '',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? indigoAccent : tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Container(
                height: 78,
                constraints: const BoxConstraints(maxWidth: 30),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isSelected ? indigoAccent.withValues(alpha: 0.55) : tokens.border),
                ),
                alignment: Alignment.bottomCenter,
                child: xp > 0
                    ? FractionallySizedBox(
                        heightFactor: factor,
                        widthFactor: 1.0,
                        child: Container(
                          decoration: BoxDecoration(color: barFill, borderRadius: BorderRadius.circular(7)),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                softWrap: true,
                textAlign: TextAlign.center,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: (isToday || isSelected) ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? indigoAccent : (isToday ? tokens.textPrimary : tokens.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
