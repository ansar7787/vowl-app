import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';

/// Clean-White Swiss Bento word row inside [WordBankScreen].
class WordBankWordTile extends StatelessWidget {
  final WordProgress word;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback onListen;

  const WordBankWordTile({
    super.key,
    required this.word,
    required this.subtitle,
    required this.onTap,
    required this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    final (badgeLabel, badgeColor, badgeIcon) = switch (word.box) {
      1 => ('Learning', indigo, Icons.school_rounded),
      0 || 2 => ('Reviewing', amber, Icons.loop_rounded),
      _ => ('Mastered', emerald, Icons.workspace_premium_rounded),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VowlBentoCard(
        borderRadius: 16,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.word,
                    softWrap: true,
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onListen,
              tooltip: 'Listen to ${word.word}',
              icon: Icon(Icons.volume_up_rounded, size: 20, color: indigo),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(badgeIcon, size: 13, color: badgeColor),
                  const SizedBox(width: 4),
                  Text(
                    badgeLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
