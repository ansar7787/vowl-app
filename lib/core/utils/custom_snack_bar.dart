import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Categorizes the styling, iconography, and semantic severity of a [CustomSnackBar].
enum CustomSnackBarType {
  /// Confirms a successful user action or reward claim.
  success,

  /// Alerts the user to a network failure, validation issue, or critical error.
  error,

  /// Provides general contextual information or informational updates.
  info,

  /// Cautions the user regarding an impending action, timeout, or resource warning.
  warning,
}

/// Floating snackbar rendered at the root overlay level.
///
/// Uses [Overlay.maybeOf(context, rootOverlay: true)] so alerts float cleanly at
/// the top above modal bottom sheets, dialogs, and navigation transitions,
/// with swipe-up dismiss, hold-to-pause reading protection, duplicate
/// suppression, reduced-motion support, and tablet width constraints.
class CustomSnackBar {
  CustomSnackBar._(); // Non-instantiable.

  static const Duration _debounceWindow = Duration(milliseconds: 750);

  static String? _lastMessage;
  static CustomSnackBarType? _lastType;
  static int? _lastShownEpochMs;
  static OverlayEntry? _currentEntry;
  static GlobalKey<_ToastOverlayWidgetState>? _activeWidgetKey;

  /// Visible for testing to reset debounce state and active overlays.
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
        if (entry.mounted) {
          entry.remove();
        }
      } catch (_) {}
    }
  }

  /// Shows a themed floating alert above all modal sheets and dialogs.
  ///
  /// [context] must be mounted — enforced via early guard.
  /// [duration] defaults to 3 seconds (or 4 seconds for errors unless overridden)
  /// and automatically pauses while the user touches/holds the banner.
  static void show({
    required BuildContext context,
    required String message,
    required CustomSnackBarType type,
    Duration? duration,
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

    // Remove any existing toast before presenting the new one.
    _cleanupEntry();

    final effectiveDuration =
        duration ??
        (type == CustomSnackBarType.error
            ? const Duration(seconds: 4)
            : const Duration(seconds: 3));

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMidnight = isDark && theme.scaffoldBackgroundColor == Colors.black;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final Color accentColor;
    final IconData icon;
    final String titleKey;
    final String titleFallback;

    switch (type) {
      case CustomSnackBarType.success:
        accentColor = isDark ? AppColors.emerald400 : AppColors.emerald600;
        icon = Icons.check_circle_rounded;
        titleKey = 'snackbar.success';
        titleFallback = 'Success';
      case CustomSnackBarType.error:
        accentColor = isDark ? AppColors.rose500 : AppColors.red500;
        icon = Icons.error_rounded;
        titleKey = 'snackbar.error';
        titleFallback = 'Error';
      case CustomSnackBarType.warning:
        accentColor = isDark ? AppColors.amber400 : AppColors.amber600;
        icon = Icons.warning_rounded;
        titleKey = 'snackbar.warning';
        titleFallback = 'Warning';
      case CustomSnackBarType.info:
        accentColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
        icon = Icons.info_rounded;
        titleKey = 'snackbar.info';
        titleFallback = 'Info';
    }

    final cardBgColor = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : Colors.white);
    final borderColor = isDark
        ? accentColor.withValues(alpha: 0.30)
        : accentColor.withValues(alpha: 0.24);
    final textColor = isDark ? Colors.white : AppColors.slate900;
    final subtextColor = isDark
        ? Colors.white.withValues(alpha: 0.76)
        : AppColors.slate600;

    final title = context.tr(titleKey, fallback: titleFallback);
    final dismissLabel = context.tr('common.dismiss', fallback: 'Dismiss');

    OverlayState? overlay;
    try {
      overlay =
          Overlay.maybeOf(context, rootOverlay: true) ??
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
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        padding: EdgeInsets.zero,
        content: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: _buildCardContent(
              title: title,
              message: trimmed,
              dismissLabel: dismissLabel,
              cardBgColor: cardBgColor,
              borderColor: borderColor,
              accentColor: accentColor,
              textColor: textColor,
              subtextColor: subtextColor,
              icon: icon,
              isDark: isDark,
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
        final safeTop = topPadding > 0 ? topPadding + 8.h : 20.h;
        final maxToastHeight =
            (MediaQuery.sizeOf(overlayContext).height * 0.36).clamp(120.0, 260.0);

        return Positioned(
          top: safeTop,
          left: 16.w,
          right: 16.w,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 460,
                maxHeight: maxToastHeight,
              ),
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
                    child: _buildCardContent(
                      title: title,
                      message: trimmed,
                      dismissLabel: dismissLabel,
                      cardBgColor: cardBgColor,
                      borderColor: borderColor,
                      accentColor: accentColor,
                      textColor: textColor,
                      subtextColor: subtextColor,
                      icon: icon,
                      isDark: isDark,
                      onDismiss: () => dismissCurrent(),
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

  static Widget _buildCardContent({
    required String title,
    required String message,
    required String dismissLabel,
    required Color cardBgColor,
    required Color borderColor,
    required Color accentColor,
    required Color textColor,
    required Color subtextColor,
    required IconData icon,
    required bool isDark,
    required VoidCallback onDismiss,
  }) {
    return Semantics(
      label: '$title: $message',
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: cardBgColor,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(14.w, 12.h, 8.w, 12.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 34.r,
                        height: 34.r,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(
                            alpha: isDark ? 0.16 : 0.11,
                          ),
                          borderRadius: BorderRadius.circular(11.r),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.24),
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(icon, color: accentColor, size: 19.r),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                color: textColor,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              message,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w500,
                                color: subtextColor,
                                height: 1.36,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Semantics(
              label: dismissLabel,
              button: true,
              child: InkWell(
                onTap: onDismiss,
                borderRadius: BorderRadius.circular(12.r),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    color: subtextColor,
                    size: 18.r,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animates the toast in smoothly from the top, pauses on touch hold,
/// and animates out cleanly on dismissal.
class _ToastOverlayWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final bool reduceMotion;
  final VoidCallback onDismissCompleted;

  const _ToastOverlayWidget({
    super.key,
    required this.child,
    required this.duration,
    required this.reduceMotion,
    required this.onDismissCompleted,
  });

  @override
  State<_ToastOverlayWidget> createState() => _ToastOverlayWidgetState();
}

class _ToastOverlayWidgetState extends State<_ToastOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  Timer? _dismissTimer;
  bool _isDismissing = false;
  bool _isPointerHeld = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: widget.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 260),
    );

    _slideAnimation = widget.reduceMotion
        ? const AlwaysStoppedAnimation<Offset>(Offset.zero)
        : Tween<Offset>(
            begin: const Offset(0, -0.5),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
          );

    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_isPointerHeld) {
        _scheduleAutoDismiss();
      }
    });

    _animController.forward();
  }

  void _scheduleAutoDismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = Timer(widget.duration, () {
      dismissAnimated();
    });
  }

  void _pauseAutoDismiss() {
    _isPointerHeld = true;
    _dismissTimer?.cancel();
    _dismissTimer = null;
  }

  void _resumeAutoDismiss() {
    if (!_isPointerHeld || _isDismissing || !mounted) return;
    _isPointerHeld = false;
    if (_animController.status == AnimationStatus.completed) {
      _scheduleAutoDismiss();
    }
  }

  /// Triggers smooth exit animation before removing the entry.
  void dismissAnimated() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    if (widget.reduceMotion) {
      widget.onDismissCompleted();
      return;
    }
    _animController.reverse().then((_) {
      if (mounted) {
        widget.onDismissCompleted();
      }
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _pauseAutoDismiss(),
      onPointerUp: (_) => _resumeAutoDismiss(),
      onPointerCancel: (_) => _resumeAutoDismiss(),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(position: _slideAnimation, child: widget.child),
      ),
    );
  }
}
