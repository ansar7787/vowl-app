import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Hairline audio preview button with subtle animated equalizer bars (`<= 140` lines).
class TtsAudioPreviewButton extends StatefulWidget {
  final bool isPlaying;
  final bool isSelected;
  final String? tooltip;
  final String? stopTooltip;
  final VoidCallback onTap;

  const TtsAudioPreviewButton({
    super.key,
    required this.isPlaying,
    required this.isSelected,
    this.tooltip,
    this.stopTooltip,
    required this.onTap,
  });

  @override
  State<TtsAudioPreviewButton> createState() => _TtsAudioPreviewButtonState();
}

class _TtsAudioPreviewButtonState extends State<TtsAudioPreviewButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant TtsAudioPreviewButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    if (widget.isPlaying && !reduceMotion) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      if (_controller.isAnimating) _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final tooltipLabel = widget.isPlaying
        ? (widget.stopTooltip ?? 'Stop voice sample')
        : (widget.tooltip ?? 'Listen to voice sample');

    return Tooltip(
      message: tooltipLabel,
      child: Material(
        color: widget.isPlaying ? indigo.withValues(alpha: 0.12) : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: widget.isPlaying ? indigo : tokens.border),
            ),
            child: Center(
              child: widget.isPlaying
                  ? (VowlMotion.shouldReduceMotion(context)
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _bar(7.0, indigo),
                            const SizedBox(width: 2),
                            _bar(12.0, indigo),
                            const SizedBox(width: 2),
                            _bar(8.5, indigo),
                          ],
                        )
                      : AnimatedBuilder(
                          animation: _controller,
                          builder: (_, _) {
                            final v = _controller.value;
                            double h(double phase) =>
                                5.0 + 7.0 * (0.5 + 0.5 * math.sin((v + phase) * 2 * math.pi));
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _bar(h(0.0), indigo),
                                const SizedBox(width: 2),
                                _bar(h(0.33), indigo),
                                const SizedBox(width: 2),
                                _bar(h(0.66), indigo),
                              ],
                            );
                          },
                        ))
                  : Icon(
                      LucideIcons.volume2,
                      size: 16,
                      color: widget.isSelected ? indigo : tokens.textSecondary,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(double height, Color color) => Container(
    width: 2.5,
    height: height,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
  );
}
