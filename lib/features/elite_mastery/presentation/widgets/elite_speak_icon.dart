import 'package:flutter/material.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';

/// Shared speaker icon across Elite Mastery games that animates to
/// [Icons.graphic_eq_rounded] while on-device [TtsService] playback is active.
class EliteSpeakIcon extends StatelessWidget {
  final Color color;
  final double size;

  const EliteSpeakIcon({
    super.key,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final speakingNotifier = di.sl.isRegistered<TtsService>()
        ? di.sl<TtsService>().isSpeakingNotifier
        : null;
    if (speakingNotifier == null) {
      return Icon(Icons.volume_up_rounded, size: size, color: color);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: speakingNotifier,
      builder: (context, speaking, _) => Icon(
        speaking ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
        size: size,
        color: color,
      ),
    );
  }
}
