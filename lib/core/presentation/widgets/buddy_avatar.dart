import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Layered SVG companion renderer stacking aura, buddy emotion, and
/// equipped slot accessories on a shared 200x200 coordinate canvas.
class BuddyAvatar extends StatelessWidget {
  static final Set<String> _precachedPaths = <String>{};

  /// Clears tracked precached SVG paths after `svg.cache` is evicted.
  static void clearPrecacheCache() => _precachedPaths.clear();

  /// Identifier of the buddy character (e.g. `'vowl_prime'`).
  final String buddyKey;

  /// Active expression key (`neutral`, `happy`, `closed`, `sad`, `worried`, `thinking`).
  final String emotion;

  /// Equipped accessory per [AccessorySlot].
  final Map<AccessorySlot, String> equipped;

  /// Square rendered width and height in logical pixels.
  final double size;

  /// Creates a [BuddyAvatar].
  const BuddyAvatar({
    super.key,
    required this.buddyKey,
    this.emotion = 'neutral',
    this.equipped = const {},
    this.size = 96,
  });

  static Future<void> _precachePath(String path) async {
    if (_precachedPaths.contains(path)) return;
    _precachedPaths.add(path);
    final ok = await VowlAssets.prewarmSvg(path);
    if (!ok) {
      _precachedPaths.remove(path);
    }
  }

  /// Pre-warms SVG vector graphics for the selected buddy and its equipped
  /// accessories so switching views has zero decode hitch.
  static Future<void> precache(
    String buddyKey, {
    String emotion = 'neutral',
    Map<AccessorySlot, String> equipped = const {},
  }) async {
    final paths = <String>[
      VowlAssets.mascotSvg(buddyKey),
      if (emotion != 'neutral') VowlAssets.mascotEmotionSvg(buddyKey, emotion),
      for (final accKey in equipped.values)
        if (VowlAssets.hasAccessory(accKey)) VowlAssets.accessorySvg(accKey),
    ];

    for (final path in paths) {
      await _precachePath(path);
    }
  }

  /// Lazily pre-warms all buddy bases and accessory shop icons for Vowl Nest.
  static Future<void> precacheShopCatalog() async {
    for (final buddyKey in VowlAssets.mascotMap.keys) {
      await _precachePath(VowlAssets.mascotSvg(buddyKey));
    }
    for (final accKey in VowlAssets.accessoryMap.keys) {
      await _precachePath(VowlAssets.accessoryShopIconSvg(accKey));
    }
  }

  Widget _buildBaseLayer() {
    final emoji = VowlAssets.getMascotEmoji(buddyKey);
    return SvgPicture.asset(
      VowlAssets.mascotEmotionSvg(buddyKey, emotion),
      width: size,
      height: size,
      fit: BoxFit.contain,
      placeholderBuilder: (_) => size >= 18
          ? ShimmerLoading.circular(width: size, height: size)
          : SizedBox(
              width: size,
              height: size,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: VowlAssets.getItemColor(
                    buddyKey,
                  ).withValues(alpha: 0.14),
                ),
              ),
            ),
      errorBuilder: (_, _, _) => SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            emoji,
            style: TextStyle(fontSize: size * 0.62, height: 1.0),
          ),
        ),
      ),
    );
  }

  Widget _buildAccessoryLayer(String asset) => SvgPicture.asset(
    asset,
    width: size,
    height: size,
    fit: BoxFit.contain,
    placeholderBuilder: (_) => SizedBox(width: size, height: size),
    errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
  );

  @override
  Widget build(BuildContext context) {
    final aura = equipped[AccessorySlot.aura];
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (VowlAssets.hasAccessory(aura))
            _buildAccessoryLayer(VowlAssets.accessorySvg(aura!)),
          _buildBaseLayer(),
          for (final slot in VowlAssets.slotPaintOrder)
            if (VowlAssets.hasAccessory(equipped[slot]))
              _buildAccessoryLayer(VowlAssets.accessorySvg(equipped[slot]!)),
        ],
      ),
    );
  }
}

/// Motion styles for [AnimatedBuddyMotion].
enum BuddyMotionKind { idle, celebrate, droop }

/// Adds gentle looping reaction motion (celebratory hop/tilt or sad slump/sway)
/// around any [BuddyAvatar] while respecting `VowlMotion.shouldReduceMotion`.
class AnimatedBuddyMotion extends StatefulWidget {
  final Widget child;
  final BuddyMotionKind kind;
  final double avatarSize;

  const AnimatedBuddyMotion({
    super.key,
    required this.child,
    this.kind = BuddyMotionKind.idle,
    this.avatarSize = 72,
  });

  @override
  State<AnimatedBuddyMotion> createState() => _AnimatedBuddyMotionState();
}

class _AnimatedBuddyMotionState extends State<AnimatedBuddyMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = VowlMotion.shouldReduceMotion(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant AnimatedBuddyMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (!_reduceMotion && widget.kind != BuddyMotionKind.idle) {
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

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion || widget.kind == BuddyMotionKind.idle) {
      return widget.child;
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _controller.value;
          double dy = 0;
          double tilt = 0;
          double scale = 1.0;
          if (widget.kind == BuddyMotionKind.celebrate) {
            final hop = math.sin(math.pi * t * 2).abs();
            dy = -0.075 * widget.avatarSize * hop;
            tilt = 2.6 * math.sin(math.pi * t * 2) * math.pi / 180;
            scale = 1.0 + 0.03 * hop;
          } else if (widget.kind == BuddyMotionKind.droop) {
            dy = 0.022 * widget.avatarSize;
            tilt = 3.2 * math.sin(math.pi * t * 2) * math.pi / 180;
            scale = 0.97;
          }
          return Transform.translate(
            offset: Offset(0, dy),
            child: Transform.rotate(
              angle: tilt,
              alignment: const Alignment(0, 0.72),
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
      ),
    );
  }
}
