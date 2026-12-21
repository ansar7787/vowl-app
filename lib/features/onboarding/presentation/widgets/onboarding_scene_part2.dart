import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_primitives.dart';

/// Slide 3: Open reward album with confetti, bouncing cover, hat, glasses, gift, and medal.
class OnboardingRewardsScene extends StatelessWidget {
  final Animation<double> entrance;
  final Animation<double> ambient;

  const OnboardingRewardsScene({
    super.key,
    required this.entrance,
    required this.ambient,
  });

  static const _confetti = [
    (x: 70.0, y: 46.0, c: Color(0xFFF59E0B), r: .5),
    (x: 250.0, y: 44.0, c: Color(0xFF6366F1), r: -.4),
    (x: 40.0, y: 150.0, c: Color(0xFFFBBF24), r: .9),
    (x: 222.0, y: 30.0, c: Color(0xFF8B5CF6), r: .2),
    (x: 334.0, y: 160.0, c: Color(0xFFF59E0B), r: -.8),
  ];

  @override
  Widget build(BuildContext context) {
    final both = Listenable.merge([entrance, ambient]);

    Widget item(String name, int i, double sign) => onbFx(both, 'rewards', name, (
      c,
    ) {
      final e = onbSeg(
        entrance,
        .15 + i * .09,
        .58 + i * .09,
        Curves.easeOutBack,
      );
      return onbFade(
        e,
        onbShift(0, (1 - e) * 14 + onbWave(ambient) * 3 * sign, c),
      );
    });

    return Stack(
      clipBehavior: Clip.none,
      children: [
        onbStill('rewards', 'base'),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: both,
            builder: (context, _) {
              final fall = onbSeg(entrance, 0, .85, Curves.easeOutQuad);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final c in _confetti)
                    Positioned(
                      left: c.x,
                      top: c.y + 26 * fall,
                      child: Opacity(
                        opacity: math.sin(math.pi * fall).clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: c.r + fall * 1.5,
                          child: Container(
                            width: 10,
                            height: 5,
                            decoration: BoxDecoration(
                              color: c.c,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        onbFx(both, 'rewards', 'album', (c) {
          final pop = onbSeg(entrance, 0, .46, Curves.easeOutBack);
          final hop = math.sin(math.pi * onbSeg(entrance, 0, .50, Curves.linear));
          return onbFade(
            pop,
            onbScaleAt(
              180,
              150,
              .88 + .12 * pop,
              onbShift(0, -12 * hop + onbWave(ambient) * 2, c),
            ),
          );
        }),
        item('hat', 0, 1),
        item('glasses', 1, -1),
        item('gift', 2, 1),
        onbFx(both, 'rewards', 'medal', (c) {
          final e = onbSeg(entrance, .40, .82, Curves.easeOutBack);
          return onbFade(
            e,
            onbScaleAt(65, 246, (.8 + .2 * e) * (1 + .04 * onbWave(ambient)), c),
          );
        }),
      ],
    );
  }
}

/// Slide 4: Two players in a 1v1 real-time word duel with cards, stopwatch, and trophy.
class OnboardingDuelScene extends StatelessWidget {
  final Animation<double> entrance;
  final Animation<double> ambient;

  const OnboardingDuelScene({
    super.key,
    required this.entrance,
    required this.ambient,
  });

  static const double _meLeft = 53;
  static const double _meTop = 121;
  static const double _oppLeft = 253;
  static const double _oppTop = 121;

  @override
  Widget build(BuildContext context) {
    final both = Listenable.merge([entrance, ambient]);

    const fallbackAvatar = ColoredBox(
      color: Color(0xFFEEF2FF),
      child: Icon(Icons.person_rounded, size: 34, color: Color(0xFFA78BFA)),
    );

    final badge = ClipOval(
      child: ColoredBox(
        color: const Color(0xFFEEF2FF),
        child: Image.asset(
          kOnboardingLogo,
          cacheWidth: 192,
          cacheHeight: 192,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallbackAvatar,
        ),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        onbStill('duel', 'base'),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: both,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(child: OnboardingStageLayer('duel', 'cardA')),
                Positioned(left: _meLeft, top: _meTop, width: 54, height: 54, child: badge),
              ],
            ),
            builder: (context, child) {
              final e = onbSeg(entrance, 0, .5, Curves.easeOutBack);
              return onbFade(e, onbShift(-60 * (1 - e), 0, child!));
            },
          ),
        ),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: both,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(child: OnboardingStageLayer('duel', 'cardB')),
                Positioned(
                  left: _oppLeft,
                  top: _oppTop,
                  width: 54,
                  height: 54,
                  child: const ClipOval(child: fallbackAvatar),
                ),
              ],
            ),
            builder: (context, child) {
              final e = onbSeg(entrance, .1, .6, Curves.easeOutBack);
              return onbFade(e, onbShift(60 * (1 - e), 0, child!));
            },
          ),
        ),
        onbFx(both, 'duel', 'trophy', (c) {
          final e = onbSeg(entrance, .55, .9);
          return onbFade(e, onbShift(0, (1 - e) * 16 + onbWave(ambient) * 2, c));
        }),
        onbFx(both, 'duel', 'vs', (c) {
          final e = onbSeg(entrance, .4, .75, Curves.easeOutBack);
          return onbFade(
            e,
            Transform.rotate(
              angle: onbWave(ambient) * .03,
              alignment: Alignment(180 / (kStageW / 2) - 1, 144 / (kStageH / 2) - 1),
              child: onbScaleAt(180, 144, (.3 + .7 * e) * (1 + .04 * onbWave(ambient)), c),
            ),
          );
        }),
        onbFx(both, 'duel', 'bubbleA', (c) {
          final e = onbSeg(entrance, .7, 1, Curves.easeOutBack);
          return onbFade(e, onbScaleAt(104, 106, .6 + .4 * e, c));
        }),
        onbFx(both, 'duel', 'bubbleB', (c) {
          final e = onbSeg(entrance, .8, 1, Curves.easeOutBack);
          return onbFade(e, onbScaleAt(256, 106, .6 + .4 * e, c));
        }),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: both,
            child: const OnboardingStageLayer('duel', 'timer'),
            builder: (context, child) {
              final e = onbSeg(entrance, .6, .9);
              return onbFade(
                e,
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    child!,
                    CustomPaint(
                      size: const Size(kStageW, kStageH),
                      painter: _DuelCountdownPainter(
                        center: const Offset(156, 56),
                        t: ambient.value,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DuelCountdownPainter extends CustomPainter {
  final Offset center;
  final double t;

  const _DuelCountdownPainter({required this.center, required this.t});

  static final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFFF59E0B);

  @override
  void paint(Canvas canvas, Size size) {
    final sweep = 2 * math.pi * (1 - (t * 2) % 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 15.5),
      -math.pi / 2,
      sweep,
      false,
      _paint,
    );
  }

  @override
  bool shouldRepaint(_DuelCountdownPainter o) => o.t != t;
}
