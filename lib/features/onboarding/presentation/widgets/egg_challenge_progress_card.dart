import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/progressive_egg_widget.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact 2027 Swiss Bento companion strip pairing [ProgressiveEggWidget] in a
/// hairline slot with check progress and 3 milestone crack nodes.
class EggChallengeProgressCard extends StatelessWidget {
  final int roundIndex;
  final int crackStage;
  final bool isShaking;

  const EggChallengeProgressCard({
    super.key,
    required this.roundIndex,
    required this.crackStage,
    required this.isShaking,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;

    final stepTitles = [
      context.tr('egg_challenge.step_listen', fallback: 'Listen & Match'),
      context.tr('egg_challenge.step_fix', fallback: 'Spot & Fix'),
      context.tr('egg_challenge.step_build', fallback: 'Build Phrase'),
    ];
    final activeTitle = stepTitles[roundIndex.clamp(0, 2)];

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            alignment: Alignment.center,
            child: ProgressiveEggWidget(
              crackStage: crackStage,
              width: 50,
              isShaking: isShaking,
              semanticsLabel: context.tr(
                'egg_challenge.egg_semantics',
                fallback: 'Your Vowl egg charging up',
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.brandTint,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        context.tr(
                          'egg_challenge.round_counter',
                          fallback: 'Check ${roundIndex + 1} of 3',
                          args: ['${roundIndex + 1}', '3'],
                        ),
                        style: textTheme.labelSmall?.copyWith(
                          color: indigo,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Text(
                      activeTitle,
                      softWrap: true,
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (int i = 0; i < 3; i++) ...[
                      if (i > 0)
                        Expanded(
                          child: Container(
                            height: 1.5,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            color: i <= crackStage ? emerald : tokens.border,
                          ),
                        ),
                      _CrackNode(
                        index: i,
                        done: i < crackStage,
                        current: i == roundIndex && i >= crackStage,
                        indigo: indigo,
                        emerald: emerald,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CrackNode extends StatelessWidget {
  final int index;
  final bool done;
  final bool current;
  final Color indigo;
  final Color emerald;

  const _CrackNode({
    required this.index,
    required this.done,
    required this.current,
    required this.indigo,
    required this.emerald,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = done
        ? emerald
        : (current ? tokens.brandTint : tokens.bentoCompartment);
    final border = done ? emerald : (current ? indigo : tokens.border);

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: current ? 1.5 : 1.0),
      ),
      alignment: Alignment.center,
      child: done
          ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
          : Text(
              '${index + 1}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 11,
                color: current ? indigo : tokens.textTertiary,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
    );
  }
}
