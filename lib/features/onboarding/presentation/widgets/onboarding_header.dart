import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_primitives.dart';

/// Top story-style progress header with live segment fill, `Vowl · X of Y`,
/// and crisp borderless `Skip` control.
class OnboardingHeader extends StatelessWidget {
  final int currentIndex;
  final int totalSlides;
  final Animation<double> autoProgress;
  final bool isLast;
  final ValueChanged<int> onSelectSlide;
  final VoidCallback onSkip;

  const OnboardingHeader({
    super.key,
    required this.currentIndex,
    required this.totalSlides,
    required this.autoProgress,
    required this.isLast,
    required this.onSelectSlide,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: List.generate(
                  totalSlides,
                  (i) => Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: i < totalSlides - 1 ? 6 : 0,
                      ),
                      child: Semantics(
                        button: true,
                        selected: i == currentIndex,
                        label: context.tr(
                          'onboarding.go_to_slide',
                          args: ['${i + 1}'],
                          fallback: 'Go to slide ${i + 1}',
                        ),
                        child: InkWell(
                          onTap: () => onSelectSlide(i),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: SizedBox(
                                height: 4,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ColoredBox(color: tokens.surfaceVariant),
                                    if (i < currentIndex)
                                      ColoredBox(color: indigo)
                                    else if (i == currentIndex)
                                      RepaintBoundary(
                                        child: AnimatedBuilder(
                                          animation: autoProgress,
                                          builder: (context, _) {
                                            return FractionallySizedBox(
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              widthFactor: autoProgress.value
                                                  .clamp(0.0, 1.0),
                                              child: ColoredBox(color: indigo),
                                            );
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.asset(
                            kOnboardingLogo,
                            width: 22,
                            height: 22,
                            cacheWidth: 96,
                            cacheHeight: 96,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: indigo,
                            ),
                          ),
                        ),
                        Text(
                          'Vowl',
                          style: textTheme.labelLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '·',
                          style: textTheme.labelMedium?.copyWith(
                            color: tokens.textTertiary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          context.tr(
                            'onboarding.step_counter',
                            args: ['${currentIndex + 1}', '$totalSlides'],
                            fallback: '${currentIndex + 1} of $totalSlides',
                          ),
                          style: textTheme.labelMedium?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (!isLast)
                    TextButton(
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.tr('onboarding.skip', fallback: 'Skip'),
                            style: textTheme.labelLarge?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: tokens.textSecondary,
                          ),
                        ],
                      ),
                    )
                  else
                    const SizedBox(height: 44),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
