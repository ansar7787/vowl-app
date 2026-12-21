import 'package:flutter/material.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_audio_pill_button.dart';

/// Unified audio pill button (`Listen` / `Hear Story`) used across Story Builder
/// Learn, Practice, and Mastery screens, delegating to [EliteAudioPillButton].
class StoryAudioPillButton extends StatelessWidget {
  final String label;
  final Color? accentColor;
  final VoidCallback onTap;

  const StoryAudioPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return EliteAudioPillButton(
      label: label,
      accentColor: accentColor,
      onTap: onTap,
    );
  }
}
