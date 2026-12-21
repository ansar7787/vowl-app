import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Clean Swiss Bento confirmation modal for leaving a lobby or forfeiting a match.
class ArenaQuitMatchDialog extends StatelessWidget {
  final VoidCallback onStay;
  final VoidCallback onForfeit;
  final bool isWaitingLobby;

  const ArenaQuitMatchDialog({
    super.key,
    required this.onStay,
    required this.onForfeit,
    this.isWaitingLobby = false,
  });

  static Future<bool?> show({
    required BuildContext context,
    required VoidCallback onForfeit,
    bool isWaitingLobby = false,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ArenaQuitMatchDialog(
        isWaitingLobby: isWaitingLobby,
        onStay: () => Navigator.of(ctx).pop(false),
        onForfeit: () {
          Navigator.of(ctx).pop(true);
          onForfeit();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final accentColor = isWaitingLobby
        ? (isDark ? AppColors.indigo400 : AppColors.indigo600)
        : tokens.error;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onStay();
      },
      child: Dialog(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.border, width: 1.0),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isWaitingLobby
                        ? LucideIcons.doorOpen
                        : LucideIcons.alertTriangle,
                    size: 22,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isWaitingLobby ? 'Leave Room?' : 'Forfeit Match?',
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isWaitingLobby
                    ? 'No opponent has joined yet. Leaving will close this room and return your 30 coins.'
                    : 'If you leave now, you forfeit this match and lose your 30 coins.',
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onStay,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  elevation: 0,
                  backgroundColor: AppColors.indigo600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isWaitingLobby ? 'Keep Waiting' : 'Keep Playing',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onForfeit,
                style: TextButton.styleFrom(
                  minimumSize: const Size(double.infinity, 40),
                ),
                child: Text(
                  isWaitingLobby ? 'Leave Room' : 'Forfeit (30 coins)',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isWaitingLobby ? tokens.textSecondary : tokens.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
