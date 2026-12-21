import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Two-stage Clean Swiss Bento coin-burst flight layer:
/// 1) Outward local scatter around the Claim button (`0.00 -> 0.24`),
/// 2) Readable sweeping Bezier arc into the Coins HUD (`0.24 -> 1.00`),
/// 3) Subtle `+N` emerald telemetry pill at pill landing (`0.68 -> 1.00`).
class HomeCoinFlightLayer extends StatefulWidget {
  final Offset origin;
  final Offset target;
  final double safeTop;
  final int coins;
  final int particleCount;
  final VoidCallback onComplete;
  final VoidCallback? onDisposeEntry;

  const HomeCoinFlightLayer({
    super.key,
    required this.origin,
    required this.target,
    required this.safeTop,
    required this.coins,
    required this.particleCount,
    required this.onComplete,
    this.onDisposeEntry,
  });

  @override
  State<HomeCoinFlightLayer> createState() => _HomeCoinFlightLayerState();
}

class _HomeCoinFlightLayerState extends State<HomeCoinFlightLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_CoinParticleSpec> _specs;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(widget.origin.dx.round() ^ widget.target.dy.round());
    _specs = List.generate(widget.particleCount, (i) {
      final angle = -math.pi + (math.pi * (i + 0.5) / widget.particleCount);
      final burstRadius = 24.0 + rng.nextDouble() * 18.0;
      final burstPos =
          widget.origin +
          Offset(
            math.cos(angle) * burstRadius,
            math.sin(angle) * burstRadius * 0.65,
          );
      final arcSide = (i.isEven ? 1 : -1) * (18.0 + rng.nextDouble() * 26.0);
      final control = Offset(
        (burstPos.dx + widget.target.dx) * 0.5 + arcSide,
        math.max(
          widget.safeTop + 10.0,
          math.min(burstPos.dy, widget.target.dy) - 44.0 - rng.nextDouble() * 28.0,
        ),
      );
      final delay = (i * 0.042).clamp(0.0, 0.25);
      return _CoinParticleSpec(
        origin: widget.origin,
        burst: burstPos,
        control: control,
        end: widget.target,
        delay: delay,
      );
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 980),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          _completed = true;
          widget.onComplete();
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    if (!_completed && widget.onDisposeEntry != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        widget.onDisposeEntry!();
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AppColorTokens>();
    final isDark = theme.brightness == Brightness.dark;
    final surface = tokens?.surface ?? theme.colorScheme.surface;
    final freshEmerald = isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            children: [
              for (final spec in _specs) _buildParticle(spec),
              if (_controller.value >= 0.68)
                _buildImpactTag(surface, freshEmerald),
            ],
          );
        },
      ),
    );
  }

  Widget _buildImpactTag(Color surface, Color emerald) {
    final t = ((_controller.value - 0.68) / 0.32).clamp(0.0, 1.0);
    final lift = Curves.easeOutCubic.transform(t) * 14.0;
    final opacity = t < 0.25
        ? (t / 0.25)
        : (1.0 - ((t - 0.25) / 0.75)).clamp(0.0, 1.0);
    return Positioned(
      left: (widget.target.dx - 22).clamp(8.0, double.infinity),
      top: math.max(widget.safeTop + 4.0, widget.target.dy - 24.0 - lift),
      child: Opacity(
        opacity: opacity,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: emerald, width: 1.0),
          ),
          child: Text(
            '+${widget.coins}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: emerald,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParticle(_CoinParticleSpec spec) {
    final raw = ((_controller.value - spec.delay) / (1.0 - spec.delay)).clamp(
      0.0,
      1.0,
    );
    if (raw <= 0.0 || raw >= 1.0) return const SizedBox.shrink();

    const split = 0.24;
    final Offset pos;
    final double scale;
    if (raw < split) {
      final t = Curves.easeOutCubic.transform(raw / split);
      pos = Offset.lerp(spec.origin, spec.burst, t)!;
      scale = 0.58 + (0.54 * t);
    } else {
      final t = Curves.easeInOutCubic.transform((raw - split) / (1.0 - split));
      final inv = 1.0 - t;
      pos = Offset(
        (inv * inv * spec.burst.dx) +
            (2 * inv * t * spec.control.dx) +
            (t * t * spec.end.dx),
        (inv * inv * spec.burst.dy) +
            (2 * inv * t * spec.control.dy) +
            (t * t * spec.end.dy),
      );
      scale = 1.12 - (0.44 * t);
    }
    final opacity = raw < 0.08
        ? (raw / 0.08)
        : (raw > 0.90 ? ((1.0 - raw) / 0.10).clamp(0.0, 1.0) : 1.0);

    return Positioned(
      left: pos.dx - 10,
      top: pos.dy - 10,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: const VowlCoinIcon(size: 20, showShadow: true),
        ),
      ),
    );
  }
}

class _CoinParticleSpec {
  final Offset origin;
  final Offset burst;
  final Offset control;
  final Offset end;
  final double delay;

  const _CoinParticleSpec({
    required this.origin,
    required this.burst,
    required this.control,
    required this.end,
    required this.delay,
  });
}
