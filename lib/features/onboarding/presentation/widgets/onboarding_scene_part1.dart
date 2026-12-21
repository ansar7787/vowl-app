import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_primitives.dart';

/// Slide 1: Microphone with pulsing violet sound waves, speech bubbles, and puzzle tiles.
class OnboardingSpeechScene extends StatelessWidget {
  final Animation<double> entrance;
  final Animation<double> ambient;

  const OnboardingSpeechScene({
    super.key,
    required this.entrance,
    required this.ambient,
  });

  @override
  Widget build(BuildContext context) {
    final both = Listenable.merge([entrance, ambient]);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        onbStill('speech', 'base'),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: both,
            builder: (context, _) => CustomPaint(
              painter: _RingsPainter(
                center: const Offset(180, 124),
                t: ambient.value,
                visible: onbSeg(entrance, .06, .45),
              ),
            ),
          ),
        ),
        onbFx(both, 'speech', 'mic', (c) {
          final e = onbSeg(entrance, 0, .42);
          return onbShift(0, onbWave(ambient) * 4 + (1 - e) * 10, onbFade(e, c));
        }),
        onbFx(both, 'speech', 'bubbleA', (c) {
          final e = onbSeg(entrance, .12, .54, Curves.easeOutBack);
          return onbFade(e, onbScaleAt(106, 112, .6 + .4 * e, c));
        }),
        onbFx(both, 'speech', 'bubbleB', (c) {
          final e = onbSeg(entrance, .20, .62, Curves.easeOutBack);
          return onbFade(e, onbScaleAt(254, 112, .6 + .4 * e, c));
        }),
        onbFx(both, 'speech', 'puzzle', (c) {
          final e = onbSeg(entrance, .28, .72);
          return onbFade(e, onbShift(0, (1 - e) * 14 + onbWave(ambient) * 3, c));
        }),
        onbFx(both, 'speech', 'tile', (c) {
          final e = onbSeg(entrance, .36, .80);
          return onbFade(e, onbShift(0, (1 - e) * 14 - onbWave(ambient) * 3, c));
        }),
      ],
    );
  }
}

class _RingsPainter extends CustomPainter {
  final Offset center;
  final double t;
  final double visible;

  const _RingsPainter({
    required this.center,
    required this.t,
    required this.visible,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (visible <= 0) return;
    for (var i = 0; i < 3; i++) {
      final p = (t * 2 + i / 3) % 1.0;
      canvas.drawCircle(
        center,
        46 + p * 48,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xFF8B5CF6).withValues(alpha: (1 - p) * .5 * visible),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter o) => o.t != t || o.visible != visible;
}

/// Slide 2: Phone camera scanning a card with corner brackets and scan line.
class OnboardingScanScene extends StatelessWidget {
  final Animation<double> entrance;
  final Animation<double> ambient;

  const OnboardingScanScene({
    super.key,
    required this.entrance,
    required this.ambient,
  });

  static const _frame = Rect.fromLTWH(142, 74, 76, 152);

  @override
  Widget build(BuildContext context) {
    final both = Listenable.merge([entrance, ambient]);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        onbStill('scan', 'base'),
        onbFx(both, 'scan', 'phone', (c) => onbShift(0, onbWave(ambient) * 3, c)),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: both,
            builder: (context, _) => Transform.translate(
              offset: Offset(0, onbWave(ambient) * 3),
              child: CustomPaint(
                painter: _ScanPainter(
                  frame: _frame,
                  t: ambient.value,
                  visible: onbSeg(entrance, 0, .36),
                ),
              ),
            ),
          ),
        ),
        onbFx(both, 'scan', 'book', (c) {
          final e = onbSeg(entrance, .12, .56);
          return onbFade(e, onbShift(-(1 - e) * 16, 0, c));
        }),
        onbFx(both, 'scan', 'cardPlant', (c) {
          final e = onbSeg(entrance, .22, .66);
          return onbFade(e, onbShift(0, (1 - e) * 12 + onbWave(ambient) * 2, c));
        }),
        onbFx(both, 'scan', 'chipOffline', (c) {
          final e = onbSeg(entrance, .32, .74);
          return onbFade(e, onbShift(0, (1 - e) * 6, c));
        }),
        onbFx(both, 'scan', 'chipLangs', (c) {
          final e = onbSeg(entrance, .40, .82);
          return onbFade(e, onbShift(0, (1 - e) * 6, c));
        }),
      ],
    );
  }
}

class _ScanPainter extends CustomPainter {
  final Rect frame;
  final double t;
  final double visible;

  const _ScanPainter({
    required this.frame,
    required this.t,
    required this.visible,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (visible <= 0) return;
    final r = frame.inflate(7 * (.5 + .5 * math.cos(t * 2 * math.pi)));
    const len = 18.0;
    final path = Path()
      ..moveTo(r.left, r.top + len)
      ..lineTo(r.left, r.top)
      ..lineTo(r.left + len, r.top)
      ..moveTo(r.right - len, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right, r.top + len)
      ..moveTo(r.right, r.bottom - len)
      ..lineTo(r.right, r.bottom)
      ..lineTo(r.right - len, r.bottom)
      ..moveTo(r.left + len, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..lineTo(r.left, r.bottom - len);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF4F46E5).withValues(alpha: visible),
    );

    final p = (t * 2) % 1.0;
    final e = Curves.easeInOut.transform(p < .5 ? p * 2 : 2 - p * 2);
    final y = frame.top + 6 + (frame.height - 12) * e;
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(frame.deflate(2), const Radius.circular(10)),
    );
    canvas.drawRect(
      Rect.fromLTRB(frame.left, y - 14, frame.right, y + 14),
      Paint()..color = const Color(0xFF6366F1).withValues(alpha: .16 * visible),
    );
    canvas.drawLine(
      Offset(frame.left + 6, y),
      Offset(frame.right - 6, y),
      Paint()
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF6366F1).withValues(alpha: visible),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScanPainter o) => o.t != t || o.visible != visible;
}
