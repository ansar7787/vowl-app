import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/home/presentation/widgets/home_coin_flight_layer.dart';

/// Launches tactile coin particles along a smooth two-stage arc from
/// [originOffset] into the Coins HUD capsule ([targetKey]) on Home claims.
///
/// Honors [VowlMotion.shouldReduceMotion] and safely no-ops visual flight if
/// no [Overlay] is present (e.g. headless widget tests).
class HomeCoinFlyOverlay {
  HomeCoinFlyOverlay._();

  /// Resolves the target offset in [overlaySize] local coordinates.
  ///
  /// When the top Coins HUD pill is scrolled off-screen (e.g. unpinned header
  /// on compact `< 580dp` viewports or `>= 1.45x` accessibility text scaling),
  /// smoothly clamps the destination to the visible top-right HUD slot so coins
  /// never shoot off-screen into negative coordinates.
  @visibleForTesting
  static Offset resolveTargetOffset({
    required Size overlaySize,
    required double safeTop,
    Offset? targetLocal,
  }) {
    final maxX = math.max<double>(24.0, overlaySize.width - 24.0);
    final maxY = math.max<double>(safeTop + 28.0, overlaySize.height - 24.0);
    final fallbackX = (overlaySize.width * 0.78).clamp(24.0, maxX).toDouble();
    final topSlotY = (safeTop + 26.0)
        .clamp(24.0, math.max<double>(24.0, overlaySize.height - 28.0))
        .toDouble();

    if (targetLocal == null) {
      return Offset(fallbackX, topSlotY);
    }

    final isTargetVisible =
        targetLocal.dy >= safeTop + 8.0 && targetLocal.dy <= maxY;

    if (isTargetVisible) {
      return Offset(
        targetLocal.dx.clamp(24.0, maxX).toDouble(),
        targetLocal.dy.clamp(safeTop + 8.0, maxY).toDouble(),
      );
    }

    final minRightX = math.min<double>(maxX, overlaySize.width * 0.50);
    return Offset(
      targetLocal.dx.clamp(minRightX, maxX).toDouble(),
      topSlotY,
    );
  }

  /// Clamps [originLocal] safely inside visible [overlaySize] viewport bounds.
  @visibleForTesting
  static Offset resolveOriginOffset({
    required Size overlaySize,
    required double safeTop,
    required Offset originLocal,
  }) {
    final maxX = math.max<double>(24.0, overlaySize.width - 24.0);
    final minY = math.min<double>(
      safeTop + 44.0,
      math.max<double>(24.0, overlaySize.height - 28.0),
    );
    final maxY = math.max<double>(minY, overlaySize.height - 28.0);
    return Offset(
      originLocal.dx.clamp(24.0, maxX).toDouble(),
      originLocal.dy.clamp(minY, maxY).toDouble(),
    );
  }

  static void launch(
    BuildContext context, {
    required Offset originOffset,
    required GlobalKey targetKey,
    required int coins,
  }) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      }
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playCoinTally(count: coins.clamp(4, 12));
      }
    } catch (_) {}

    if (VowlMotion.shouldReduceMotion(context)) return;

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    final hasOverlayBox =
        overlayBox != null && overlayBox.hasSize && overlayBox.attached;
    final overlaySize = hasOverlayBox
        ? overlayBox.size
        : MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top;

    final originLocal = hasOverlayBox
        ? overlayBox.globalToLocal(originOffset)
        : originOffset;
    final resolvedOrigin = resolveOriginOffset(
      overlaySize: overlaySize,
      safeTop: safeTop,
      originLocal: originLocal,
    );

    Offset? rawTargetLocal;
    final targetBox =
        targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (targetBox != null && targetBox.hasSize && targetBox.attached) {
      final globalTarget = targetBox.localToGlobal(
        targetBox.size.center(Offset.zero),
      );
      rawTargetLocal = hasOverlayBox
          ? overlayBox.globalToLocal(globalTarget)
          : globalTarget;
    }
    final resolvedTarget = resolveTargetOffset(
      overlaySize: overlaySize,
      safeTop: safeTop,
      targetLocal: rawTargetLocal,
    );

    final particleCount = coins >= 80 ? 8 : 6;
    late OverlayEntry entry;
    void removeEntry() {
      if (entry.mounted) {
        entry.remove();
      }
    }
    entry = OverlayEntry(
      builder: (_) => HomeCoinFlightLayer(
        origin: resolvedOrigin,
        target: resolvedTarget,
        safeTop: safeTop,
        coins: coins,
        particleCount: particleCount,
        onComplete: removeEntry,
        onDisposeEntry: removeEntry,
      ),
    );
    overlay.insert(entry);
  }
}
