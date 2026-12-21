import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/story_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean-Slate 2027 Swiss Bento story-beat modal presenting narrative moments
/// before milestone levels without glassmorphism or gradients.
class StoryDialogueBox extends StatelessWidget {
  final StoryBeat beat;
  final VoidCallback onDismiss;

  const StoryDialogueBox({
    super.key,
    required this.beat,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = CategoryColors.accessibleAccent(
      beat.themeColor,
      isDark: context.isDark,
    );
    final mascotId = context.select<AuthBloc, String>(
      (b) => b.state.user?.vowlMascot ?? 'vowl_prime',
    );
    final level = context.select<AuthBloc, int>(
      (b) => b.state.user?.level ?? 1,
    );

    return Material(
      color: Colors.transparent,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: VowlBentoCard(
              borderRadius: 18,
              borderColor: accent,
              borderWidth: 1.5,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          beat.title,
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: accent,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: VowlMascot(
                      state: VowlMascotState.happy,
                      size: 84,
                      useFloatingAnimation: false,
                      level: level,
                      mascotId: mascotId,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.border, width: 1.0),
                    ),
                    child: Text(
                      beat.text,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  VowlBentoButton(
                    label: context
                        .tr('story.start_journey', fallback: 'START JOURNEY')
                        .toUpperCase(),
                    backgroundColor: accent,
                    trailingIcon: Icons.arrow_forward_rounded,
                    onTap: onDismiss,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
