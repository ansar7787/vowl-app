import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

enum CategoryFilterMode { all, needsStars, unstarted }

/// Sticky Clean Swiss Bento top bar for [CategoryGamesPage].
class CategoryGamesTopBar extends StatelessWidget {
  final String title;
  final int gameCount;
  final VoidCallback onBack;

  const CategoryGamesTopBar({
    super.key,
    required this.title,
    required this.gameCount,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: Material(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onBack,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border, width: 1.0),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 17,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              softWrap: true,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Text(
              '$gameCount',
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hairline `All | Needs 3★ | Unstarted` filter strip on [CategoryGamesPage].
class CategoryGamesFilterRow extends StatelessWidget {
  final CategoryFilterMode selected;
  final Color accent;
  final ValueChanged<CategoryFilterMode> onSelect;

  const CategoryGamesFilterRow({
    super.key,
    required this.selected,
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final items = <(CategoryFilterMode, String)>[
      (CategoryFilterMode.all, context.tr('games.filter_all', fallback: 'All')),
      (
        CategoryFilterMode.needsStars,
        context.tr('games.intent_stars', fallback: 'Needs 3★'),
      ),
      (
        CategoryFilterMode.unstarted,
        context.tr('games.intent_new', fallback: 'Unstarted'),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Material(
              color: selected == items[i].$1 ? accent : tokens.surface,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onSelect(items[i].$1),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected == items[i].$1 ? accent : tokens.border,
                      width: 1.0,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    items[i].$2,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: selected == items[i].$1
                          ? FontWeight.w900
                          : FontWeight.w700,
                      color: selected == items[i].$1
                          ? Colors.white
                          : tokens.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
