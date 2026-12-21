import 'dart:async';
import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

part 'custom_snack_bar_overlay.dart';

/// Categorizes the styling, iconography, and semantic severity of a [CustomSnackBar].
enum CustomSnackBarType {
  success,
  error,
  info,
  warning,
}

/// Clean-White Swiss Bento floating alert rendered at the root overlay level.
class CustomSnackBar {
  CustomSnackBar._();

  static const Duration _debounceWindow = Duration(milliseconds: 750);

  static String? _lastMessage;
  static CustomSnackBarType? _lastType;
  static int? _lastShownEpochMs;
  static OverlayEntry? _currentEntry;
  static GlobalKey<_ToastOverlayWidgetState>? _activeWidgetKey;

  @visibleForTesting
  static void resetDebounce() {
    _clearDebounceState();
    _cleanupEntry();
  }

  static void _clearDebounceState() {
    _lastMessage = null;
    _lastType = null;
    _lastShownEpochMs = null;
  }

  /// Dismisses any currently visible toast overlay.
  static void dismissCurrent() {
    _clearDebounceState();
    if (_activeWidgetKey?.currentState != null) {
      _activeWidgetKey!.currentState!.dismissAnimated();
    } else {
      _cleanupEntry();
    }
  }

  static void _cleanupEntry() {
    _activeWidgetKey = null;
    final entry = _currentEntry;
    _currentEntry = null;
    if (entry != null) {
      try {
        if (entry.mounted) entry.remove();
      } catch (_) {}
    }
  }

  /// Shows a floating Clean-White Swiss Bento alert above dialogs and sheets.
  static void show({
    required BuildContext context,
    required String message,
    required CustomSnackBarType type,
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!context.mounted) return;
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (_lastMessage == trimmed &&
        _lastType == type &&
        _lastShownEpochMs != null &&
        (now - _lastShownEpochMs!) < _debounceWindow.inMilliseconds) {
      return;
    }
    _lastMessage = trimmed;
    _lastType = type;
    _lastShownEpochMs = now;
    _cleanupEntry();

    final effectiveDuration = duration ??
        (type == CustomSnackBarType.error
            ? const Duration(seconds: 4)
            : const Duration(seconds: 3));

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tokens = theme.extension<AppColorTokens>() ??
        (isDark ? AppColorTokens.dark : AppColorTokens.light);
    final textTheme = theme.textTheme;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final (accentColor, icon, titleKey, titleFallback) = switch (type) {
      CustomSnackBarType.success => (
        isDark ? AppColors.emerald400 : AppColors.emerald600,
        Icons.check_circle_rounded,
        'snackbar.success',
        'Success',
      ),
      CustomSnackBarType.error => (
        tokens.error,
        Icons.error_rounded,
        'snackbar.error',
        'Error',
      ),
      CustomSnackBarType.warning => (
        isDark ? AppColors.amber400 : AppColors.amber600,
        Icons.warning_rounded,
        'snackbar.warning',
        'Warning',
      ),
      CustomSnackBarType.info => (
        isDark ? AppColors.indigo400 : AppColors.indigo600,
        Icons.info_rounded,
        'snackbar.info',
        'Info',
      ),
    };

    final title = context.tr(titleKey, fallback: titleFallback);
    final dismissLabel = context.tr('common.dismiss', fallback: 'Dismiss');

    OverlayState? overlay;
    try {
      overlay = Overlay.maybeOf(context, rootOverlay: true) ??
          Overlay.maybeOf(context);
    } catch (_) {
      overlay = null;
    }

    if (overlay == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      final fallbackSnackBar = SnackBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        behavior: SnackBarBehavior.floating,
        duration: effectiveDuration,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        padding: EdgeInsets.zero,
        content: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: _ToastBentoCard(
              title: title,
              message: trimmed,
              dismissLabel: dismissLabel,
              cardBgColor: tokens.surface,
              borderColor: tokens.border,
              trackColor: tokens.borderSubtle,
              accentColor: accentColor,
              textColor: tokens.textPrimary,
              subtextColor: tokens.textSecondary,
              icon: icon,
              textTheme: textTheme,
              isDark: isDark,
              actionLabel: actionLabel,
              onAction: onAction,
              onDismiss: () {
                _clearDebounceState();
                try {
                  ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
                } catch (_) {}
              },
            ),
          ),
        ),
      );
      try {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(fallbackSnackBar);
      } catch (_) {}
      return;
    }

    final widgetKey = GlobalKey<_ToastOverlayWidgetState>();
    _activeWidgetKey = widgetKey;

    OverlayEntry? entry;
    entry = OverlayEntry(
      builder: (overlayContext) {
        final topPadding = MediaQuery.viewPaddingOf(overlayContext).top;
        final safeTop = topPadding > 0 ? topPadding + 8 : 20.0;
        final maxToastHeight =
            (MediaQuery.sizeOf(overlayContext).height * 0.36).clamp(120.0, 260.0);

        return Positioned(
          top: safeTop,
          left: 16,
          right: 16,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 460, maxHeight: maxToastHeight),
              child: Material(
                type: MaterialType.transparency,
                child: _ToastOverlayWidget(
                  key: widgetKey,
                  duration: effectiveDuration,
                  reduceMotion: reduceMotion,
                  onDismissCompleted: () {
                    if (entry?.mounted == true) {
                      try {
                        entry!.remove();
                      } catch (_) {}
                    }
                    if (_currentEntry == entry) {
                      _currentEntry = null;
                      _activeWidgetKey = null;
                    }
                  },
                  child: Dismissible(
                    key: UniqueKey(),
                    direction: DismissDirection.up,
                    onDismissed: (_) {
                      _clearDebounceState();
                      if (entry?.mounted == true) {
                        try {
                          entry!.remove();
                        } catch (_) {}
                      }
                      if (_currentEntry == entry) {
                        _currentEntry = null;
                        _activeWidgetKey = null;
                      }
                    },
                    child: _ToastBentoCard(
                      title: title,
                      message: trimmed,
                      dismissLabel: dismissLabel,
                      cardBgColor: tokens.surface,
                      borderColor: tokens.border,
                      trackColor: tokens.borderSubtle,
                      accentColor: accentColor,
                      textColor: tokens.textPrimary,
                      subtextColor: tokens.textSecondary,
                      icon: icon,
                      textTheme: textTheme,
                      isDark: isDark,
                      actionLabel: actionLabel,
                      onAction: onAction == null
                          ? null
                          : () {
                              dismissCurrent();
                              onAction();
                            },
                      onDismiss: dismissCurrent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }
}
