import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_frame.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_slides_data.dart';

export 'package:vowl/features/onboarding/presentation/widgets/onboarding_slides_data.dart';

/// Centered hero illustration + editorial title + equal-width 3-column Swiss
/// Bento highlight cards matching the balanced vertical rhythm of all 4 slides.
class OnboardingSlideView extends StatefulWidget {
  final int index;
  final OnboardingSlideData slide;
  final PageController pageController;
  final bool reduceMotion;
  final Animation<double> entrance;
  final Animation<double> ambient;

  const OnboardingSlideView({
    super.key,
    required this.index,
    required this.slide,
    required this.pageController,
    required this.reduceMotion,
    required this.entrance,
    required this.ambient,
  });

  @override
  State<OnboardingSlideView> createState() => _OnboardingSlideViewState();
}

class _OnboardingSlideViewState extends State<OnboardingSlideView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return LayoutBuilder(
      builder: (context, constraints) {
        final illH = (constraints.maxHeight * 0.39).clamp(144.0, 236.0);
        final imageToTitleGap = (constraints.maxHeight * 0.032).clamp(12.0, 20.0);
        final subtitleToCardsGap = (constraints.maxHeight * 0.034).clamp(12.0, 22.0);
        final expectedContentH = illH + imageToTitleGap + 78.0 + subtitleToCardsGap + 98.0;
        final outerGap = ((constraints.maxHeight - expectedContentH) / 2).clamp(8.0, 56.0);
        final useWrapFallback = constraints.maxWidth < 310 || textScale >= 1.6;

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: outerGap),
                    AnimatedBuilder(
                      animation: widget.pageController,
                      builder: (context, child) {
                        var parallax = 0.0;
                        if (!widget.reduceMotion &&
                            widget.pageController.hasClients &&
                            widget.pageController.position.haveDimensions) {
                          parallax = ((widget.pageController.page ??
                                      widget.index.toDouble()) -
                                  widget.index)
                              .clamp(-1.0, 1.0);
                        }
                        return Transform.translate(
                          offset: Offset(parallax * -20, 0),
                          child: child,
                        );
                      },
                      child: OnboardingSceneFrame(
                        slideIndex: widget.index,
                        height: illH,
                        entrance: widget.entrance,
                        ambient: widget.ambient,
                      ),
                    ),
                    SizedBox(height: imageToTitleGap),
                    Text(
                      context.tr(
                        widget.slide.headlineKey,
                        fallback: widget.slide.headline,
                      ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        widget.slide.subtitleKey,
                        fallback: widget.slide.subtitle,
                      ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        height: 1.44,
                      ),
                    ),
                    SizedBox(height: subtitleToCardsGap),
                    if (useWrapFallback)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cap in widget.slide.capabilities)
                            Container(
                              constraints: const BoxConstraints(
                                minHeight: 84,
                                minWidth: 112,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: tokens.border,
                                  width: 1.0,
                                ),
                              ),
                              child: _BentoFeatureCell(cap: cap),
                            ),
                        ],
                      )
                    else
                      Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        foregroundDecoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: tokens.border, width: 1.0),
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                int i = 0;
                                i < widget.slide.capabilities.length;
                                i++
                              ) ...[
                                if (i > 0)
                                  Container(width: 1.0, color: tokens.border),
                                Expanded(
                                  child: _BentoFeatureCell(
                                    cap: widget.slide.capabilities[i],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    SizedBox(height: outerGap),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BentoFeatureCell extends StatelessWidget {
  final OnboardingCapabilityChip cap;

  const _BentoFeatureCell({required this.cap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tokens.brandTint,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: indigo.withValues(alpha: 0.20)),
            ),
            child: Icon(cap.icon, size: 17, color: indigo),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Center(
              child: Text(
                context.tr(cap.labelKey, fallback: cap.label),
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                  height: 1.24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
