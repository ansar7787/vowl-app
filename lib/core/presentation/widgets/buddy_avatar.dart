import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';

/// Layered SVG companion renderer stacking aura, buddy emotion, and
/// equipped slot accessories on a shared 200x200 coordinate canvas.
class BuddyAvatar extends StatelessWidget {
  static final Set<String> _precachedPaths = <String>{};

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
    try {
      final loader = SvgAssetLoader(path);
      await vg.loadPicture(loader, null);
    } catch (_) {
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
