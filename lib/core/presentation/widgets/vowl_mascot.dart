import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';

/// Emotional and pedagogical states expressed by the [VowlMascot].
enum VowlMascotState {
  /// Default idle resting pose.
  neutral,

  /// Celebratory pose for successful answers and milestone achievements.
  happy,

  /// Concerned expression when player uses a hint or hesitates.
  worried,

  /// Disappointed expression on wrong answer or defeat.
  sad,

  /// Inquisitive contemplation state while AI/loading or pondering instructions.
  thinking,

  /// Active learning pose holding curriculum materials.
  studying,

  /// Closed-eyes calm/idle expression after prolonged inactivity.
  closed,

  /// Resting night-time state when app is idle.
  sleeping,
}

// ---------------------------------------------------------------------------
// Selector data class — targeted BlocSelector payload, rebuilt only when
// mascot-relevant user fields change (level, mascot, accessory).
// ---------------------------------------------------------------------------

@immutable
class _MascotUserData extends Equatable {
  final int level;
  final String? vowlMascot;
  final Map<AccessorySlot, String> equippedAccessories;

  const _MascotUserData({
    required this.level,
    this.vowlMascot,
    this.equippedAccessories = const {},
  });

  @override
  List<Object?> get props => [
    level,
    vowlMascot,
    equippedAccessories,
  ];
}

/// Interactive companion avatar showing the SVG buddy with progressive
/// aura states, equipped multi-slot accessories, and state expressions.
class VowlMascot extends StatelessWidget {
  final VowlMascotState state;
  final double? size;
  final bool useFloatingAnimation;
  final String? accessoryId;
  final Map<AccessorySlot, String>? equippedAccessories;
  final String? mascotId;
  final int level;

  const VowlMascot({
    super.key,
    this.state = VowlMascotState.neutral,
    this.size,
    this.useFloatingAnimation = true,
    this.accessoryId,
    this.equippedAccessories,
    this.mascotId,
    this.level = 1,
  });

  String get _emotionKey => switch (state) {
    VowlMascotState.happy => 'happy',
    VowlMascotState.sad => 'sad',
    VowlMascotState.worried => 'worried',
    VowlMascotState.thinking || VowlMascotState.studying => 'thinking',
    VowlMascotState.closed || VowlMascotState.sleeping => 'closed',
    VowlMascotState.neutral => 'neutral',
  };

  @override
  Widget build(BuildContext context) {
    // HIGH FIX: BlocSelector rebuilds ONLY when mascot-relevant user data
    // changes. Previously BlocBuilder rebuilt on every AuthState change.
    return BlocSelector<AuthBloc, AuthState, _MascotUserData>(
      selector: (s) => _MascotUserData(
        level: s.user?.level ?? 1,
        vowlMascot: s.user?.vowlMascot,
        equippedAccessories:
            s.user?.effectiveEquippedAccessories ?? const {},
      ),
      builder: (context, userData) {
        final reduceMotion = VowlMotion.shouldReduceMotion(context);
        final effectiveMascotId = VowlAssets.resolveMascotKey(
          mascotId ?? userData.vowlMascot,
        );
        final botSize = size ?? 120.r;

        final Map<AccessorySlot, String> effectiveEquipped;
        if (equippedAccessories != null) {
          effectiveEquipped = equippedAccessories!;
        } else if (VowlAssets.hasAccessory(accessoryId)) {
          effectiveEquipped = {
            VowlAssets.getAccessorySlot(accessoryId!): accessoryId!,
          };
        } else {
          effectiveEquipped = userData.equippedAccessories;
        }

        // ── Base SVG buddy + multi-slot accessories ────────────────────────
        Widget bot = BuddyAvatar(
          buddyKey: effectiveMascotId,
          emotion: _emotionKey,
          equipped: effectiveEquipped,
          size: botSize,
        );

        // ── Level-based aura (≥50) ────────────────────────────────────────
        if (level >= 50) {
          Widget aura = Container(
            width: botSize * 0.9,
            height: botSize * 0.9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (level >= 100 ? Colors.amberAccent : Colors.blueAccent)
                      .withValues(alpha: 0.3),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
          );
          if (!reduceMotion) {
            aura = aura
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(1, 1),
                  end: const Offset(1.1, 1.1),
                  duration: 2.seconds,
                );
          }
          bot = Stack(alignment: Alignment.center, children: [aura, bot]);
        }

        // ── Static (no floating) ──────────────────────────────────────────
        if (!useFloatingAnimation) {
          return RepaintBoundary(child: bot);
        }

        // ── Floating + state animations ───────────────────────────────────
        var animatedBot = bot;
        if (!reduceMotion) {
          final isCalm =
              state == VowlMascotState.sleeping ||
              state == VowlMascotState.closed;
          animatedBot = animatedBot
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(
                begin: isCalm ? -2 : -5,
                end: isCalm ? 2 : 5,
                duration: isCalm ? 4000.ms : 2000.ms,
                curve: Curves.easeInOutQuad,
              );

          if (state == VowlMascotState.happy) {
            animatedBot = animatedBot
                .animate()
                .scale(
                  begin: const Offset(1, 1),
                  end: const Offset(1.12, 1.12),
                  duration: 350.ms,
                )
                .then()
                .scale(
                  begin: const Offset(1.12, 1.12),
                  end: const Offset(1, 1),
                  duration: 350.ms,
                );
          }

          if (state == VowlMascotState.worried) {
            animatedBot = animatedBot
                .animate()
                .shake(hz: 6, curve: Curves.easeInOut);
          }

          if (state == VowlMascotState.thinking) {
            animatedBot = animatedBot.animate().rotate(
              begin: -0.06,
              end: 0.06,
              duration: 2.seconds,
              curve: Curves.easeInOut,
            );
          }
        }

        return RepaintBoundary(child: animatedBot);
      },
    );
  }
}
