import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_part1.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_part2.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_primitives.dart';

/// Slide asset layers pre-warmed by [OnboardingPage].
const List<List<String>> kOnboardingSlideAssetLayers = [
  [
    'assets/illustrations/onb_speech_base.svg',
    'assets/illustrations/onb_speech_mic.svg',
    'assets/illustrations/onb_speech_bubbleA.svg',
    'assets/illustrations/onb_speech_bubbleB.svg',
    'assets/illustrations/onb_speech_puzzle.svg',
    'assets/illustrations/onb_speech_tile.svg',
  ],
  [
    'assets/illustrations/onb_scan_base.svg',
    'assets/illustrations/onb_scan_phone.svg',
    'assets/illustrations/onb_scan_book.svg',
    'assets/illustrations/onb_scan_cardPlant.svg',
    'assets/illustrations/onb_scan_chipOffline.svg',
    'assets/illustrations/onb_scan_chipLangs.svg',
  ],
  [
    'assets/illustrations/onb_rewards_base.svg',
    'assets/illustrations/onb_rewards_album.svg',
    'assets/illustrations/onb_rewards_hat.svg',
    'assets/illustrations/onb_rewards_glasses.svg',
    'assets/illustrations/onb_rewards_medal.svg',
    'assets/illustrations/onb_rewards_gift.svg',
  ],
  [
    'assets/illustrations/duel_base.svg',
    'assets/illustrations/duel_cardA.svg',
    'assets/illustrations/duel_cardB.svg',
    'assets/illustrations/duel_trophy.svg',
    'assets/illustrations/duel_vs.svg',
    'assets/illustrations/duel_bubbleA.svg',
    'assets/illustrations/duel_bubbleB.svg',
    'assets/illustrations/duel_timer.svg',
  ],
];

/// Pre-warms SVG illustration layers for [slideIndex] without blocking frames.
void prewarmOnboardingSlideAssets(int slideIndex) {
  if (slideIndex < 0 || slideIndex >= kOnboardingSlideAssetLayers.length) return;
  for (final path in kOnboardingSlideAssetLayers[slideIndex]) {
    VowlAssets.prewarmSvg(path);
  }
}

/// Clean-White Swiss Bento hero showcase framing the 360x320 animated vector stage
/// with a subtle hairline circular ring and tactile tap-bounce (zero gradients/shadows).
class OnboardingSceneFrame extends StatefulWidget {
  final int slideIndex;
  final double height;
  final Animation<double> entrance;
  final Animation<double> ambient;

  const OnboardingSceneFrame({
    super.key,
    required this.slideIndex,
    required this.height,
    required this.entrance,
    required this.ambient,
  });

  @override
  State<OnboardingSceneFrame> createState() => _OnboardingSceneFrameState();
}

class _OnboardingSceneFrameState extends State<OnboardingSceneFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tapScale = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 1.0,
    end: 0.96,
  ).animate(CurvedAnimation(parent: _tapScale, curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _tapScale.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _tapScale.forward().then((_) {
      if (mounted) _tapScale.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = widget.slideIndex.clamp(0, 3);
    final tokens = context.tokens;
    final haloSize = widget.height * 0.94;
    final ringColor = context.isDark
        ? AppColors.indigo500.withValues(alpha: 0.22)
        : AppColors.indigo500.withValues(alpha: 0.14);

    final scene = switch (safeIndex) {
      0 => OnboardingSpeechScene(entrance: widget.entrance, ambient: widget.ambient),
      1 => OnboardingScanScene(entrance: widget.entrance, ambient: widget.ambient),
      2 => OnboardingRewardsScene(entrance: widget.entrance, ambient: widget.ambient),
      _ => OnboardingDuelScene(entrance: widget.entrance, ambient: widget.ambient),
    };

    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: widget.height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            IgnorePointer(
              child: Container(
                width: haloSize,
                height: haloSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.bentoCompartment,
                  border: Border.all(color: ringColor, width: 1.0),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: AnimatedBuilder(
                animation: _scale,
                builder: (context, child) =>
                    Transform.scale(scale: _scale.value, child: child),
                child: Semantics(
                  image: true,
                  excludeSemantics: true,
                  child: FittedBox(
                    child: SizedBox(
                      width: kStageW,
                      height: kStageH,
                      child: RepaintBoundary(child: scene),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
