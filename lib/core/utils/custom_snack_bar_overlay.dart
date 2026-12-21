part of 'custom_snack_bar.dart';

class _ToastBentoCard extends StatelessWidget {
  final String title, message, dismissLabel;
  final Color cardBgColor, borderColor, trackColor, accentColor, textColor, subtextColor;
  final IconData icon;
  final TextTheme textTheme;
  final bool isDark;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;
  final Animation<double>? progress;

  const _ToastBentoCard({
    required this.title,
    required this.message,
    required this.dismissLabel,
    required this.cardBgColor,
    required this.borderColor,
    required this.trackColor,
    required this.accentColor,
    required this.textColor,
    required this.subtextColor,
    required this.icon,
    required this.textTheme,
    required this.isDark,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title: $message',
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: cardBgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ExcludeSemantics(
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: isDark ? 0.16 : 0.10),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: Icon(icon, color: accentColor, size: 17),
                            ),
                          ),
                          const SizedBox(width: 10),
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
                                    style: textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    message,
                                    softWrap: true,
                                    style: textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: subtextColor,
                                      height: 1.35,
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
                  if (actionLabel != null && onAction != null)
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        actionLabel!,
                        style: textTheme.labelMedium?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  Semantics(
                    label: dismissLabel,
                    button: true,
                    child: InkWell(
                      onTap: onDismiss,
                      borderRadius: BorderRadius.circular(10),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                        child: Icon(Icons.close_rounded, color: subtextColor, size: 17),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (progress != null)
              AnimatedBuilder(
                animation: progress!,
                builder: (_, _) => ColoredBox(
                  color: trackColor,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: progress!.value.clamp(0.0, 1.0),
                      child: Container(height: 2.5, color: accentColor),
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
    with TickerProviderStateMixin {
  late final AnimationController _animController;
  late final AnimationController _countdownController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  Timer? _dismissTimer;
  bool _isDismissing = false;
  bool _isPointerHeld = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 220));
    _countdownController = AnimationController(vsync: this, duration: widget.duration, value: 1.0);
    _slideAnimation = widget.reduceMotion
        ? const AlwaysStoppedAnimation<Offset>(Offset.zero)
        : Tween<Offset>(begin: const Offset(0, -0.45), end: Offset.zero).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic));
    _fadeAnimation = CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic);
    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_isPointerHeld) _scheduleAutoDismiss();
    });
    _animController.forward();
  }

  void _scheduleAutoDismiss() {
    _dismissTimer?.cancel();
    final remainingFrac = _countdownController.value.clamp(0.05, 1.0);
    final remainingMs = (widget.duration.inMilliseconds * remainingFrac).round();
    if (!widget.reduceMotion) _countdownController.reverse();
    _dismissTimer = Timer(widget.reduceMotion ? widget.duration : Duration(milliseconds: remainingMs), dismissAnimated);
  }

  void _pauseAutoDismiss() {
    _isPointerHeld = true;
    _dismissTimer?.cancel();
    _dismissTimer = null;
    if (!widget.reduceMotion) _countdownController.stop();
  }

  void _resumeAutoDismiss() {
    if (!_isPointerHeld || _isDismissing || !mounted) return;
    _isPointerHeld = false;
    if (_animController.status == AnimationStatus.completed) _scheduleAutoDismiss();
  }

  void dismissAnimated() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _countdownController.stop();
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    if (widget.reduceMotion) {
      widget.onDismissCompleted();
      return;
    }
    _animController.reverse().then((_) {
      if (mounted) widget.onDismissCompleted();
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _animController.dispose();
    _countdownController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final childWidget = widget.child;
    Widget content = childWidget;
    if (childWidget is Dismissible && childWidget.child is _ToastBentoCard) {
      final card = childWidget.child as _ToastBentoCard;
      content = Dismissible(
        key: childWidget.key ?? UniqueKey(),
        direction: childWidget.direction,
        onDismissed: childWidget.onDismissed,
        child: _ToastBentoCard(
          title: card.title,
          message: card.message,
          dismissLabel: card.dismissLabel,
          cardBgColor: card.cardBgColor,
          borderColor: card.borderColor,
          trackColor: card.trackColor,
          accentColor: card.accentColor,
          textColor: card.textColor,
          subtextColor: card.subtextColor,
          icon: card.icon,
          textTheme: card.textTheme,
          isDark: card.isDark,
          actionLabel: card.actionLabel,
          onAction: card.onAction,
          onDismiss: card.onDismiss,
          progress: widget.reduceMotion ? null : _countdownController,
        ),
      );
    }

    return Listener(
      onPointerDown: (_) => _pauseAutoDismiss(),
      onPointerUp: (_) => _resumeAutoDismiss(),
      onPointerCancel: (_) => _resumeAutoDismiss(),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(position: _slideAnimation, child: content),
      ),
    );
  }
}
