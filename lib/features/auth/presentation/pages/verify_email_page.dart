import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/auth_error_handler.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/email_launcher.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';
import 'package:vowl/features/auth/presentation/widgets/verify_email_widgets.dart';

/// Clean-White Swiss Bento email verification gate (`/verify-email`).
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  Timer? _verificationTimer;
  Timer? _resendCooldownTimer;
  bool _hasAutoDispatched = false;

  final ValueNotifier<EmailDeliveryStatus> _deliveryStatus = ValueNotifier(EmailDeliveryStatus.sending);
  final ValueNotifier<bool> _canResendEmail = ValueNotifier(false);
  final ValueNotifier<int> _secondsRemaining = ValueNotifier(15);
  final ValueNotifier<bool> _isLoggingOut = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _verificationTimer = Timer.periodic(const Duration(seconds: 3), (_) => _triggerVerificationCheck());
    _startResendCooldown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasAutoDispatched) return;
      _hasAutoDispatched = true;
      if (context.read<AuthBloc>().state.user?.isEmailVerified == true) return;
      _requestVerificationEmail();
    });
  }

  @override
  void dispose() {
    _verificationTimer?.cancel();
    _resendCooldownTimer?.cancel();
    _deliveryStatus.dispose();
    _canResendEmail.dispose();
    _secondsRemaining.dispose();
    _isLoggingOut.dispose();
    super.dispose();
  }

  void _triggerVerificationCheck() {
    if (_isLoggingOut.value || !mounted) return;
    if (context.read<AuthBloc>().state.status != AuthStatus.authenticated) return;
    context.read<AuthBloc>().add(const AuthReloadUser());
  }

  void _requestVerificationEmail() {
    _deliveryStatus.value = EmailDeliveryStatus.sending;
    context.read<AuthBloc>().add(const AuthSendEmailVerificationRequested());
  }

  void _startResendCooldown() {
    _canResendEmail.value = false;
    _secondsRemaining.value = 15;
    _resendCooldownTimer?.cancel();
    _resendCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining.value > 0) {
        _secondsRemaining.value--;
      } else {
        _canResendEmail.value = true;
        timer.cancel();
      }
    });
  }

  Future<void> _openEmailApp() async {
    try {
      final success = await EmailLauncher.openInbox();
      if (!success && mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'auth.cannot_open_email_app',
            fallback: 'Could not open email app. Please check your inbox manually.',
          ),
          type: CustomSnackBarType.info,
        );
      }
    } catch (_) {
      if (mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'auth.cannot_open_email_app',
            fallback: 'Could not open email app. Please check your inbox manually.',
          ),
          type: CustomSnackBarType.info,
        );
      }
    }
  }

  Future<void> _signOut() async {
    final authBloc = context.read<AuthBloc>();
    final networkMsg = context.tr(
      'auth.error.network_unreachable',
      fallback: 'No internet connection. Please check your network and try again.',
    );
    final networkInfo = di.sl.isRegistered<NetworkInfo>() ? di.sl<NetworkInfo>() : null;
    if (networkInfo != null && !await networkInfo.hasRealConnection) {
      if (mounted) {
        triggerAuthErrorHaptic();
        CustomSnackBar.show(context: context, message: networkMsg, type: CustomSnackBarType.error);
      }
      return;
    }
    if (!mounted) return;
    _isLoggingOut.value = true;
    _verificationTimer?.cancel();
    _resendCooldownTimer?.cancel();
    authBloc.add(const AuthLogoutRequested());
  }

  void _onAuthChanged(BuildContext context, AuthState state) {
    if (state.user?.isEmailVerified == true) {
      _verificationTimer?.cancel();
      return;
    }
    if (state.message == 'auth.email_verification_sent') {
      _deliveryStatus.value = EmailDeliveryStatus.sent;
      _startResendCooldown();
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'auth.email_verification_sent',
          fallback: 'Verification link sent! Take a quick peek in your inbox.',
        ),
        type: CustomSnackBarType.success,
      );
      context.read<AuthBloc>().add(const AuthClearMessage());
      return;
    }
    if (state.message != null) {
      _isLoggingOut.value = false;
      _deliveryStatus.value = EmailDeliveryStatus.failed;
      triggerAuthErrorHaptic();
      CustomSnackBar.show(
        context: context,
        message: context.tr(AuthErrorHandler.getKey(state.message!)),
        type: CustomSnackBarType.error,
      );
      context.read<AuthBloc>().add(const AuthClearMessage());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) =>
          p.user?.isEmailVerified != c.user?.isEmailVerified ||
          p.status != c.status ||
          (p.message != c.message && c.message != null),
      listener: _onAuthChanged,
      child: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (p, c) => p.status != c.status || p.user != c.user,
        builder: (context, state) {
          return ValueListenableBuilder<bool>(
            valueListenable: _isLoggingOut,
            builder: (context, isLoggingOut, _) {
              final signingOut =
                  isLoggingOut ||
                  state.status == AuthStatus.loggingOut ||
                  state.status == AuthStatus.unauthenticated;
              final reduceMotion = VowlMotion.shouldReduceMotion(context);
              return AuthCanvasShell(
                isBusy: signingOut,
                child: AnimatedSwitcher(
                  duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: signingOut
                      ? AuthLoadingCoverCard(
                          key: const ValueKey('verify_loading_cover'),
                          title: context.tr('settings.signing_out_overlay', fallback: 'Signing out...'),
                          statusSteps: [
                            context.tr('auth.step_saving_progress', fallback: 'Saving your progress'),
                            context.tr('auth.step_securing_account', fallback: 'Securing your account'),
                            context.tr('auth.step_clearing_session', fallback: 'Clearing session'),
                          ],
                        )
                      : VowlBentoCard(
                          key: const ValueKey('verify_form_card'),
                          padding: EdgeInsets.zero,
                          borderRadius: 16,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AuthBrandCardHeader(
                                heroEnabled: false,
                                leadingBadge: const VerifyEmailIconHeader(),
                                title: context.tr('auth.verify_email_title', fallback: 'Verify your email'),
                                subtitle: context.tr(
                                  'auth.verify_email_description',
                                  fallback: 'We sent a verification link to your email. Please click the link to verify your account.',
                                ),
                              ),
                              if (state.user?.email.isNotEmpty ?? false) ...[
                                Divider(height: 1, thickness: 1, color: context.tokens.border),
                                VerifyEmailRecipientHeader(email: state.user?.email),
                              ],
                              Divider(height: 1, thickness: 1, color: context.tokens.border),
                              ValueListenableBuilder<EmailDeliveryStatus>(
                                valueListenable: _deliveryStatus,
                                builder: (_, status, _) => VerifyEmailStatusStrip(deliveryStatus: status),
                              ),
                              Divider(height: 1, thickness: 1, color: context.tokens.border),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    OpenEmailAppButton(onPressed: _openEmailApp),
                                    const SizedBox(height: 10),
                                    VerifyConfirmationButton(onPressed: _triggerVerificationCheck),
                                    const SizedBox(height: 10),
                                    ListenableBuilder(
                                      listenable: Listenable.merge([_canResendEmail, _secondsRemaining]),
                                      builder: (_, _) => VerifyEmailUtilityRow(
                                        canResendEmail: _canResendEmail.value,
                                        secondsRemaining: _secondsRemaining.value,
                                        onResend: _requestVerificationEmail,
                                        onSignOut: _signOut,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
