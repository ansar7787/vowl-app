import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Mood expressions supported by Vowl's official 1v1 opponent buddy (Revo).
enum OpponentMood {
  neutral,
  happy,
  closed,
  sad,
  smug,
  determined,
  thinking,
  surprised,
  worried,
  win,
  loss,
}

/// Layered SVG renderer for Vowl's official app opponent buddy (Revo).
///
/// Strictly isolated from user-selectable/buyable buddies. Supports animated
/// `win` wing-flap bounces and `loss` slumps on the same 200x200 coordinate
/// system as [BuddyAvatar], plus zero-hitch SVG precaching.
class OpponentBuddy extends StatefulWidget {
  const OpponentBuddy({
    super.key,
    this.mood = OpponentMood.neutral,
    this.size = 96,
    this.enableMotion = true,
  });

  /// Active emotional expression.
  final OpponentMood mood;

  /// Square rendered width and height in logical pixels.
  final double size;

  /// Enables looping win/loss motion when `VowlMotion.shouldReduceMotion` is false.
  final bool enableMotion;

  static final Set<String> _precachedPaths = <String>{};

  /// Clears tracked precached SVG paths after `svg.cache` is evicted.
  static void clearPrecacheCache() => _precachedPaths.clear();

  static Future<void> _precachePath(String path) async {
    if (_precachedPaths.contains(path)) return;
    _precachedPaths.add(path);
    final ok = await VowlAssets.prewarmSvg(path);
    if (!ok) {
      _precachedPaths.remove(path);
    }
  }

  /// Pre-warms core opponent layers and [moods] so mid-duel swaps render instantly.
  static Future<void> precache({
    List<OpponentMood> moods = OpponentMood.values,
  }) async {
    final paths = <String>{
      for (final base in const [
        'vex_shadow',
        'vex_feet',
        'vex_tufts_normal',
        'vex_tufts_perk',
        'vex_tufts_droop',
        'vex_wing_left',
        'vex_wing_right',
        'vex_body',
        'vex_scarf',
      ])
        VowlAssets.opponentLayerSvg(base),
      for (final m in moods) ...[
        VowlAssets.opponentLayerSvg('vex_eyes_${m.name}'),
        VowlAssets.opponentLayerSvg('vex_brows_${m.name}'),
        if (_extras.contains(m))
          VowlAssets.opponentLayerSvg('vex_extra_${m.name}'),
      ],
    };
    for (final path in paths) {
      await _precachePath(path);
    }
  }

  static const Set<OpponentMood> _extras = {
    OpponentMood.thinking,
    OpponentMood.surprised,
    OpponentMood.worried,
    OpponentMood.win,
    OpponentMood.loss,
    OpponentMood.sad,
  };

  @override
  State<OpponentBuddy> createState() => _OpponentBuddyState();
}

class _OpponentBuddyState extends State<OpponentBuddy>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _reduceMotion = false;

  static const Map<OpponentMood, List<double>> _wings = {
    OpponentMood.determined: [6.0, -6.0],
    OpponentMood.thinking: [0.0, -38.0],
    OpponentMood.surprised: [30.0, -30.0],
    OpponentMood.worried: [-10.0, 10.0],
    OpponentMood.win: [62.0, -62.0],
    OpponentMood.loss: [-16.0, 16.0],
    OpponentMood.sad: [-12.0, 12.0],
  };

  static const Map<OpponentMood, String> _tufts = {
    OpponentMood.surprised: 'perk',
    OpponentMood.win: 'perk',
    OpponentMood.loss: 'droop',
    OpponentMood.sad: 'droop',
  };

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = VowlMotion.shouldReduceMotion(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant OpponentBuddy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood ||
        oldWidget.enableMotion != widget.enableMotion) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final shouldLoop =
        widget.enableMotion &&
        !_reduceMotion &&
        (widget.mood == OpponentMood.win || widget.mood == OpponentMood.loss);
    if (shouldLoop) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _layer(String name, {bool showPlaceholder = false}) {
    return SvgPicture.asset(
      VowlAssets.opponentLayerSvg(name),
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      placeholderBuilder: (_) => showPlaceholder && widget.size >= 18
          ? ShimmerLoading.circular(width: widget.size, height: widget.size)
          : SizedBox(width: widget.size, height: widget.size),
      errorBuilder: (_, _, _) => showPlaceholder
          ? SizedBox(
              width: widget.size,
              height: widget.size,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.violet500.withValues(alpha: 0.14),
                ),
                child: Center(
                  child: Text(
                    '🦉',
                    style: TextStyle(fontSize: widget.size * 0.56, height: 1.0),
                  ),
                ),
              ),
            )
          : SizedBox(width: widget.size, height: widget.size),
    );
  }

  // Pivot of each wing (56,124) / (144,124) in a 200x200 box.
  Widget _wing(String name, double degrees, Alignment pivot) =>
      Transform.rotate(
        angle: degrees * math.pi / 180,
        alignment: pivot,
        child: _layer(name),
      );

  @override
  Widget build(BuildContext context) {
    final mood = widget.mood;
    final moodName = mood.name;
    final wingAngles = _wings[mood] ?? const [0.0, 0.0];

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, _) {
            final t = _controller.value;
            double dy = 0;
            double tilt = 0;
            double flap = 0;
            if (!_reduceMotion && widget.enableMotion) {
              if (mood == OpponentMood.win) {
                dy = -0.08 * widget.size * math.sin(math.pi * t * 2).abs();
                flap = 16 * math.sin(math.pi * t * 4);
              } else if (mood == OpponentMood.loss) {
                dy = 0.015 * widget.size;
                tilt = 3 * math.sin(math.pi * t * 2) * math.pi / 180;
              }
            }
            return Stack(
              children: [
                _layer('vex_shadow'),
                Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.rotate(
                    angle: tilt,
                    alignment: const Alignment(0, 0.76),
                    child: Stack(
                      children: [
                        _layer('vex_feet'),
                        _layer('vex_tufts_${_tufts[mood] ?? 'normal'}'),
                        _wing(
                          'vex_wing_left',
                          wingAngles[0] + flap,
                          const Alignment(-0.44, 0.24),
                        ),
                        _wing(
                          'vex_wing_right',
                          wingAngles[1] - flap,
                          const Alignment(0.44, 0.24),
                        ),
                        _layer('vex_body', showPlaceholder: true),
                        _layer('vex_scarf'),
                        _layer('vex_eyes_$moodName'),
                        _layer('vex_brows_$moodName'),
                        if (OpponentBuddy._extras.contains(mood))
                          _layer('vex_extra_$moodName'),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
