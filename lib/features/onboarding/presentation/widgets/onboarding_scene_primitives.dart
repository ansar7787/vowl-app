import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Vowl brand mark used inside onboarding header and Duel slide.
const String kOnboardingLogo = 'assets/images/vowl_logo.webp';

/// Authoring dimensions shared by every layered SVG illustration scene.
const double kStageW = 360.0;
const double kStageH = 320.0;

/// Eased `0..1` progress of [anim] between [begin] and [end].
double onbSeg(
  Animation<double> anim,
  double begin,
  double end, [
  Curve curve = Curves.easeOutCubic,
]) {
  final t = ((anim.value - begin) / (end - begin)).clamp(0.0, 1.0);
  return curve.transform(t);
}

/// Seamlessly looping sine wave across integer [cycles].
double onbWave(Animation<double> anim, [double cycles = 1]) =>
    math.sin(anim.value * cycles * 2 * math.pi);

/// Renders one SVG layer authored on the 360x320 stage.
class OnboardingStageLayer extends StatelessWidget {
  final String scene;
  final String name;

  const OnboardingStageLayer(this.scene, this.name, {super.key});

  @override
  Widget build(BuildContext context) {
    final path = scene == 'duel'
        ? 'assets/illustrations/duel_$name.svg'
        : 'assets/illustrations/onb_${scene}_$name.svg';
    return SvgPicture.asset(
      path,
      width: kStageW,
      height: kStageH,
      fit: BoxFit.contain,
      placeholderBuilder: (_) => const SizedBox.shrink(),
    );
  }
}

Widget onbStill(String scene, String name) =>
    Positioned.fill(child: OnboardingStageLayer(scene, name));

Widget onbFx(
  Listenable anim,
  String scene,
  String name,
  Widget Function(Widget child) wrap,
) => Positioned.fill(
  child: AnimatedBuilder(
    animation: anim,
    child: OnboardingStageLayer(scene, name),
    builder: (context, child) => wrap(child!),
  ),
);

Widget onbFade(double opacity, Widget child) =>
    Opacity(opacity: opacity.clamp(0.0, 1.0), child: child);

Widget onbShift(double dx, double dy, Widget child) =>
    Transform.translate(offset: Offset(dx, dy), child: child);

Widget onbScaleAt(double px, double py, double scale, Widget child) =>
    Transform.scale(
      scale: scale,
      alignment: Alignment(px / (kStageW / 2) - 1, py / (kStageH / 2) - 1),
      child: child,
    );
