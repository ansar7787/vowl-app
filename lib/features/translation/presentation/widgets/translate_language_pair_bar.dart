import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';

/// Unified bidirectional language switcher strip on `/translate`.
class TranslateLanguagePairBar extends StatelessWidget {
  final String sourceLanguage;
  final String? targetLanguage;
  final List<String> downloadedLanguages;
  final double swapTurns;
  final VoidCallback onPickSource;
  final VoidCallback onSwap;
  final VoidCallback onPickTarget;

  const TranslateLanguagePairBar({
    super.key,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.downloadedLanguages,
    required this.swapTurns,
    required this.onPickSource,
    required this.onSwap,
    required this.onPickTarget,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final resolvedTarget = targetLanguage ??
        context.tr(
          'translation.select_target_language',
          fallback: 'Choose Language',
        );

    return VowlBentoCard(
      borderRadius: 16,
      backgroundColor: tokens.surfaceVariant,
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          Expanded(
            child: _LangSideButton(
              label: sourceLanguage,
              isReady: downloadedLanguages.contains(sourceLanguage),
              readyColor: emerald,
              onTap: onPickSource,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              button: true,
              label: context.tr(
                'translation.swap_languages',
                fallback: 'Swap languages',
              ),
              child: Material(
                color: tokens.surface,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onSwap,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.border),
                    ),
                    alignment: Alignment.center,
                    child: reduceMotion
                        ? Icon(Icons.swap_horiz_rounded, color: indigo, size: 20)
                        : AnimatedRotation(
                            turns: swapTurns,
                            duration: VowlMotion.fast,
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              Icons.swap_horiz_rounded,
                              color: indigo,
                              size: 20,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _LangSideButton(
              label: resolvedTarget,
              isReady: downloadedLanguages.contains(resolvedTarget),
              readyColor: emerald,
              onTap: onPickTarget,
            ),
          ),
        ],
      ),
    );
  }
}

class _LangSideButton extends StatelessWidget {
  final String label;
  final bool isReady;
  final Color readyColor;
  final VoidCallback onTap;

  const _LangSideButton({
    required this.label,
    required this.isReady,
    required this.readyColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                TranslationService.getFlag(label),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (isReady) ...[
                const SizedBox(width: 5),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: readyColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
