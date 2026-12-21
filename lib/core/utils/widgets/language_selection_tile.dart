import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';

/// Single Swiss Bento row inside [LanguageSelectionBottomSheet].
class LanguageSelectionTile extends StatelessWidget {
  final String language;
  final bool isSelected;
  final bool isDownloaded;
  final double? downloadProgress;
  final VoidCallback onTapRow;
  final VoidCallback onTapDownload;
  final VoidCallback onTapDelete;

  const LanguageSelectionTile({
    super.key,
    required this.language,
    required this.isSelected,
    required this.isDownloaded,
    required this.downloadProgress,
    required this.onTapRow,
    required this.onTapDownload,
    required this.onTapDelete,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final isDownloading = downloadProgress != null;
    final isEnglishSource = language == 'English';

    return Material(
      color: isSelected ? indigo.withValues(alpha: 0.08) : tokens.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTapRow,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? indigo : tokens.border,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Text(
                TranslationService.getFlag(language),
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language,
                      softWrap: true,
                      style: textTheme.bodyLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w700,
                      ),
                    ),
                    if (isDownloading) ...[
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (downloadProgress ?? 0.0) > 0.0
                              ? downloadProgress
                              : null,
                          minHeight: 4,
                          backgroundColor: tokens.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation<Color>(indigo),
                        ),
                      ),
                    ] else if (isDownloaded)
                      Text(
                        context.tr(
                          'translation.downloaded_offline',
                          fallback: 'Ready offline',
                        ),
                        style: textTheme.labelSmall?.copyWith(
                          color: emerald,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isSelected)
                Icon(Icons.check_circle_rounded, color: indigo, size: 20)
              else if (isDownloading)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(indigo),
                  ),
                )
              else if (!isDownloaded)
                IconButton(
                  onPressed: onTapDownload,
                  tooltip: context.tr(
                    'translation.download',
                    fallback: 'Download offline pack',
                  ),
                  icon: Icon(
                    Icons.download_for_offline_outlined,
                    size: 20,
                    color: indigo,
                  ),
                ),
              if (isDownloaded && !isEnglishSource)
                IconButton(
                  onPressed: onTapDelete,
                  tooltip: context.tr(
                    'translation.delete_pack',
                    fallback: 'Delete offline pack',
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: tokens.textTertiary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
