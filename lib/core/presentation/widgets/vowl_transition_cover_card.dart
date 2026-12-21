import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared 2-compartment 2027 Clean-White Swiss Bento transition card with subtle
/// Vowl emblem pulse, cycling status messages, and a slim `4dp` Indigo bar.
class VowlTransitionCoverCard extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<String>? statusSteps;

  const VowlTransitionCoverCard({
    super.key,
    required this.title,
    this.subtitle,
    this.statusSteps,
  });

  @override
  State<VowlTransitionCoverCard> createState() => _VowlTransitionCoverCardState();
}

class _VowlTransitionCoverCardState extends State<VowlTransitionCoverCard> {
  Timer? _stepTimer;
  int _stepIndex = 0;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant VowlTransitionCoverCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title ||
        oldWidget.statusSteps?.length != widget.statusSteps?.length) {
      _stepIndex = 0;
      _syncTimer();
    }
  }

  void _syncTimer() {
    _stepTimer?.cancel();
    _stepTimer = null;
    final steps = widget.statusSteps;
    if (steps == null || steps.length <= 1 || VowlMotion.lowAnimationModeOverride.value) {
      return;
    }
    _stepTimer = Timer.periodic(const Duration(milliseconds: 1350), (_) {
      if (!mounted) return;
      setState(() => _stepIndex = (_stepIndex + 1) % steps.length);
    });
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final steps = widget.statusSteps;
    final activeSubtitle = (steps != null && steps.isNotEmpty)
        ? steps[_stepIndex % steps.length]
        : widget.subtitle;

    final logoTile = Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      child: Image.asset(
        'assets/images/vowl_logo.webp',
        cacheWidth: 144,
        cacheHeight: 144,
        fit: BoxFit.contain,
        semanticLabel: context.tr('auth.brand_logo_label', fallback: 'Vowl logo'),
        errorBuilder: (_, _, _) => Center(
          child: Text(
            'V',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: indigo),
          ),
        ),
      ),
    );

    final emblem = reduceMotion
        ? logoTile
        : RepaintBoundary(
            child: logoTile
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.04, 1.04),
                  duration: 1100.ms,
                  curve: Curves.easeInOut,
                ),
          );

    return Semantics(
      liveRegion: true,
      label: activeSubtitle != null ? '${widget.title} $activeSubtitle' : widget.title,
      child: VowlBentoCard(
        borderRadius: 16,
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  emblem,
                  const SizedBox(height: 16),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (activeSubtitle != null && activeSubtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      child: Text(
                        activeSubtitle,
                        key: ValueKey<String>(activeSubtitle),
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: tokens.border),
            Container(
              color: tokens.bentoCompartment,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  minHeight: 4,
                  value: reduceMotion ? 0.65 : null,
                  backgroundColor: tokens.borderSubtle,
                  color: indigo,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
