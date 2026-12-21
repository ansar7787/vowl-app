import 'package:flutter/material.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/presentation/widgets/report_category_row.dart';

enum _PillarFilter { all, active, focus }

/// Filterable 9-pillar curriculum breakdown Bento card for `/progress-dashboard`.
class ReportCategoryMasteryCard extends StatefulWidget {
  final UserEntity user;
  const ReportCategoryMasteryCard({super.key, required this.user});

  @override
  State<ReportCategoryMasteryCard> createState() =>
      _ReportCategoryMasteryCardState();
}

class _ReportCategoryMasteryCardState extends State<ReportCategoryMasteryCard> {
  _PillarFilter _filter = _PillarFilter.all;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final allItems = [
      for (final cat in QuestType.values)
        (cat: cat, stats: CategoryGamesLogic.getCategoryStats(widget.user, cat.serializedName)),
    ];

    final activeItems = allItems.where((e) => e.stats.completedLevels > 0).toList();
    final focusItems = allItems.where((e) => e.stats.progress < 1.0).toList()
      ..sort((a, b) => a.stats.progress.compareTo(b.stats.progress));

    final visible = switch (_filter) {
      _PillarFilter.all => allItems,
      _PillarFilter.active => activeItems,
      _PillarFilter.focus => focusItems,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('report.pillars_header', fallback: 'SKILL PILLARS'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                '${activeItems.length}/${allItems.length} Active',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FilterChip(
                      label: 'All (${allItems.length})',
                      selected: _filter == _PillarFilter.all,
                      indigoAccent: indigoAccent,
                      onTap: () => setState(() => _filter = _PillarFilter.all),
                    ),
                    _FilterChip(
                      label: 'Active (${activeItems.length})',
                      selected: _filter == _PillarFilter.active,
                      indigoAccent: indigoAccent,
                      onTap: () => setState(() => _filter = _PillarFilter.active),
                    ),
                    _FilterChip(
                      label: 'Focus (${focusItems.length})',
                      selected: _filter == _PillarFilter.focus,
                      indigoAccent: indigoAccent,
                      onTap: () => setState(() => _filter = _PillarFilter.focus),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: tokens.border),
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    _filter == _PillarFilter.active
                        ? context.tr(
                            'report.no_active_pillars',
                            fallback: 'Complete your first level to unlock active pillar stats.',
                          )
                        : context.tr(
                            'report.all_pillars_mastered',
                            fallback: 'All 9 pillars mastered!',
                          ),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: tokens.textSecondary),
                  ),
                )
              else
                for (int i = 0; i < visible.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: tokens.border),
                  ReportCategoryRow(category: visible[i].cat, stats: visible[i].stats),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color indigoAccent;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.indigoAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    return Material(
      color: selected ? indigoAccent.withValues(alpha: isDark ? 0.22 : 0.12) : tokens.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? indigoAccent.withValues(alpha: 0.45) : tokens.border),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: selected ? indigoAccent : tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
