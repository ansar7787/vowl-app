import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';

/// Calm Clean Swiss Bento matching indicator with optional shareable room code.
class ArenaMatchingLoader extends StatefulWidget {
  final String? roomCode;
  final String? customMessage;
  final bool showShareCode;
  final VoidCallback? onCancel;

  const ArenaMatchingLoader({
    super.key,
    this.roomCode,
    this.customMessage,
    this.showShareCode = false,
    this.onCancel,
  });

  @override
  State<ArenaMatchingLoader> createState() => _ArenaMatchingLoaderState();
}

class _ArenaMatchingLoaderState extends State<ArenaMatchingLoader>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _swordController;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _swordRotation;

  int _messageIndex = 0;
  static const List<String> _statusMessages = [
    'Finding an opponent...',
    'Connecting to match...',
    'Setting up questions...',
    'Almost ready...',
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );

    _swordController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _swordRotation = Tween<double>(begin: -0.08, end: 0.08).animate(
      CurvedAnimation(parent: _swordController, curve: Curves.easeInOut),
    );

    _pulseController.addStatusListener((status) {
      if (status == AnimationStatus.forward && mounted) {
        setState(
          () => _messageIndex = (_messageIndex + 1) % _statusMessages.length,
        );
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _swordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final displayMessage =
        widget.customMessage ?? _statusMessages[_messageIndex];

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: VowlBentoCard(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (!reduceMotion)
                        AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (_, _) {
                            final scale = 0.8 + (_pulseAnimation.value * 0.40);
                            final opacity =
                                (1.0 - _pulseAnimation.value).clamp(0.0, 1.0);
                            return Container(
                              width: 88 * scale,
                              height: 88 * scale,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: brandAccent.withValues(
                                    alpha: opacity * 0.45,
                                  ),
                                  width: 1.8,
                                ),
                              ),
                            );
                          },
                        ),
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.indigo600,
                        ),
                      ),
                      if (reduceMotion)
                        const Icon(
                          LucideIcons.swords,
                          size: 28,
                          color: Colors.white,
                        )
                      else
                        AnimatedBuilder(
                          animation: _swordRotation,
                          builder: (_, _) => Transform.rotate(
                            angle: _swordRotation.value * math.pi,
                            child: const Icon(
                              LucideIcons.swords,
                              size: 28,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Finding a match',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: brandAccent,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  displayMessage,
                  key: ValueKey(displayMessage),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                    height: 1.3,
                  ),
                ),
              ),
              if (widget.showShareCode && widget.roomCode != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: brandAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Room code',
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.roomCode!.toUpperCase(),
                              softWrap: true,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.3,
                                color: tokens.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy Code',
                        icon: Icon(
                          LucideIcons.copy,
                          size: 18,
                          color: brandAccent,
                        ),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: widget.roomCode!.toUpperCase(),
                            ),
                          );
                          CustomSnackBar.show(
                            context: context,
                            message:
                                'Room code copied to clipboard. Share it with a friend.',
                            type: CustomSnackBarType.success,
                            duration: const Duration(seconds: 2),
                          );
                        },
                      ),
                      IconButton(
                        tooltip: 'Share Match Invite',
                        icon: Icon(
                          LucideIcons.share2,
                          size: 18,
                          color: brandAccent,
                        ),
                        onPressed: () {
                          final code = widget.roomCode!.toUpperCase();
                          SharePlus.instance.share(
                            ShareParams(
                              text:
                                  'I am waiting for you in a Vowl 1v1 match.\nRoom Code: $code\n\n${AppUrls.duel(code)}',
                              subject: '1v1 Vocabulary Match Invite',
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Waiting for your friend to enter this code in Vowl...',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
              if (widget.onCancel != null) ...[
                const SizedBox(height: 14),
                TextButton(
                  onPressed: widget.onCancel,
                  child: Text(
                    widget.showShareCode ? 'Leave Room' : 'Cancel',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
