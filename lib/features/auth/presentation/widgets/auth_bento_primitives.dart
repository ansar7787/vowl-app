import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

export 'package:vowl/features/auth/presentation/widgets/auth_bento_buttons.dart';

/// Respects user Haptic Settings instead of calling raw platform vibration directly.
void triggerAuthErrorHaptic() {
  try {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().error();
  } catch (_) {}
}

void showAuthBlocSnackBar(BuildContext context, AuthState state) {
  final msg = state.message;
  if (msg == null || msg.isEmpty) return;
  final isWarning = msg.contains('security') || msg.contains('cancelled');
  final isSuccess =
      msg == 'auth.email_verification_sent' ||
      msg == 'settings_dialogs.account_deleted_success' ||
      msg.contains('success');
  final isError =
      msg.contains('error') ||
      msg.contains('failed') ||
      msg.contains('unreachable') ||
      msg.contains('invalid');

  final type = isSuccess
      ? CustomSnackBarType.success
      : (isError || (state.status == AuthStatus.unauthenticated && !isWarning))
      ? CustomSnackBarType.error
      : isWarning
      ? CustomSnackBarType.warning
      : CustomSnackBarType.info;

  if (type == CustomSnackBarType.error || type == CustomSnackBarType.warning) {
    triggerAuthErrorHaptic();
  }
  CustomSnackBar.show(context: context, message: context.tr(msg), type: type);
}

/// Responsive Clean-White Swiss Bento Auth frame (`maxWidth: 420`):
/// renders an optional flat Swiss [AppBar] back action when [onTopBarBack] is set.
class AuthCanvasShell extends StatelessWidget {
  final bool isBusy;
  final VoidCallback? onSystemBack;
  final VoidCallback? onTopBarBack;
  final Widget child;

  const AuthCanvasShell({
    super.key,
    this.isBusy = false,
    this.onSystemBack,
    this.onTopBarBack,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final tokens = context.tokens;
    final backLabel = context.tr('common.back', fallback: 'Back');

    return PopScope(
      canPop: !isBusy && onSystemBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isBusy) {
          onSystemBack?.call();
        }
      },
      child: AbsorbPointer(
        absorbing: isBusy,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: Scaffold(
            backgroundColor: bg,
            resizeToAvoidBottomInset: false,
            appBar: onTopBarBack == null
                ? null
                : AppBar(
                    backgroundColor: bg,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    surfaceTintColor: Colors.transparent,
                    automaticallyImplyLeading: false,
                    leading: IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
                      tooltip: backLabel,
                      onPressed: onTopBarBack,
                    ),
                  ),
            body: SafeArea(
              top: onTopBarBack == null,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      onTopBarBack == null ? 16 : 8,
                      20,
                      MediaQuery.viewInsetsOf(context).bottom + 20,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 36).clamp(0.0, double.infinity),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: child,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented `[ Log In | Sign Up ]` compartment bar — supports compact pill
/// inside Option 3 [AuthBrandCardHeader] or full-width bar when [compact] is false.
class AuthModeSegmentSwitcher extends StatelessWidget {
  final bool isLoginActive;
  final VoidCallback onSelectLogin;
  final VoidCallback onSelectSignUp;
  final bool compact;

  const AuthModeSegmentSwitcher({
    super.key,
    required this.isLoginActive,
    required this.onSelectLogin,
    required this.onSelectSignUp,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stretch = !compact ||
            (constraints.hasBoundedWidth && constraints.maxWidth < 290) ||
            textScale >= 1.45;
        return Container(
          padding: EdgeInsets.all(stretch ? 5 : 3),
          decoration: BoxDecoration(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(stretch ? 11 : 10),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            mainAxisSize: stretch ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (stretch) ...[
                Expanded(
                  child: _ModeTab(
                    label: context.tr('auth.login', fallback: 'Log In'),
                    selected: isLoginActive,
                    compact: !stretch,
                    onTap: onSelectLogin,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _ModeTab(
                    label: context.tr('auth.signup', fallback: 'Sign Up'),
                    selected: !isLoginActive,
                    compact: !stretch,
                    onTap: onSelectSignUp,
                  ),
                ),
              ] else ...[
                Flexible(
                  child: _ModeTab(
                    label: context.tr('auth.login', fallback: 'Log In'),
                    selected: isLoginActive,
                    compact: true,
                    onTap: onSelectLogin,
                  ),
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: _ModeTab(
                    label: context.tr('auth.signup', fallback: 'Sign Up'),
                    selected: !isLoginActive,
                    compact: true,
                    onTap: onSelectSignUp,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final radius = BorderRadius.circular(compact ? 7 : 10);
    return Material(
      color: selected ? tokens.surface : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: compact ? 7 : 10,
            horizontal: compact ? 11 : 8,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: selected ? Border.all(color: tokens.border) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            softWrap: true,
            textAlign: TextAlign.center,
            style: (compact
                    ? Theme.of(context).textTheme.labelMedium
                    : Theme.of(context).textTheme.labelLarge)
                ?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? indigo : tokens.textSecondary,
                ),
          ),
        ),
      ),
    );
  }
}
