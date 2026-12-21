import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_transition_cover_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento blocking overlay with cycling localized status steps
/// and zero backdrop blur or decorative shimmer animations.
class LoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? message;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading) return child;
    final tokens = context.tokens;
    final title =
        message ?? context.tr('loading.synchronizing_title', fallback: 'Synchronizing');
    final steps = [
      context.tr('loading.status_encrypting', fallback: 'Encrypting session'),
      context.tr('loading.status_syncing', fallback: 'Syncing progress'),
      context.tr('loading.status_finalizing', fallback: 'Finalizing quest data'),
      context.tr('loading.status_securing', fallback: 'Securing environment'),
      context.tr('loading.status_optimizing', fallback: 'Optimizing assets'),
    ];

    return Stack(
      children: [
        child,
        Positioned.fill(
          child: AbsorbPointer(
            child: ColoredBox(
              color: tokens.scrim,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: VowlTransitionCoverCard(
                      title: title,
                      statusSteps: steps,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
