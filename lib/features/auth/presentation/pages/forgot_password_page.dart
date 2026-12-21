import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/forgot_password_cubit.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';
import 'package:vowl/features/auth/presentation/widgets/forgot_password_widgets.dart';

/// Clean-White Swiss Bento password-recovery screen (`/forgot-password`).
class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ForgotPasswordCubit>(),
      child: const ForgotPasswordView(),
    );
  }
}

/// Main recovery view for [ForgotPasswordPage].
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState>();
  final _emailFocus = FocusNode();

  void _submitForm(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      TextInput.finishAutofillContext();
      context.read<ForgotPasswordCubit>().sendPasswordResetEmail();
    } else {
      triggerAuthErrorHaptic();
    }
  }

  void _navigateToLogin(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.canPop() ? context.pop() : context.go(AppRouter.loginRoute);
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ForgotPasswordCubit, ForgotPasswordState>(
      listenWhen: (p, c) =>
          p.errorMessage != c.errorMessage || p.successMessage != c.successMessage,
      listener: (context, state) {
        if (state.successMessage != null) {
          CustomSnackBar.show(
            context: context,
            message: context.tr(state.successMessage!),
            type: CustomSnackBarType.success,
          );
        } else if (state.errorMessage != null) {
          triggerAuthErrorHaptic();
          CustomSnackBar.show(
            context: context,
            message: context.tr(state.errorMessage!),
            type: CustomSnackBarType.error,
          );
        }
      },
      child: BlocBuilder<ForgotPasswordCubit, ForgotPasswordState>(
        buildWhen: (p, c) => p.isSubmitting != c.isSubmitting || p.isSuccess != c.isSuccess,
        builder: (context, state) {
          final tokens = context.tokens;
          return AuthCanvasShell(
            isBusy: state.isSubmitting,
            onTopBarBack: () => _navigateToLogin(context),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: VowlBentoCard(
                  padding: EdgeInsets.zero,
                  borderRadius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthBrandCardHeader(
                        heroEnabled: false,
                        leadingBadge: const ForgotPasswordHeaderBadge(),
                        title: context.tr('auth.forgot_swiss_title', fallback: 'Reset password'),
                        subtitle: context.tr(
                          'auth.forgot_swiss_subtitle',
                          fallback: "We'll email you a reset link",
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: tokens.border),
                      if (state.isSuccess)
                        ForgotPasswordSuccessCard(
                          email: state.email,
                          onBackToLogin: () => _navigateToLogin(context),
                        )
                      else ...[
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ForgotPasswordEmailInput(
                                fieldKey: _emailKey,
                                focusNode: _emailFocus,
                                contrastColor: tokens.textPrimary,
                                onSubmitted: () => _submitForm(context),
                              ),
                              const SizedBox(height: 16),
                              SendResetLinkButton(
                                isSubmitting: state.isSubmitting,
                                onPressed: () => _submitForm(context),
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: tokens.border),
                        Container(
                          color: tokens.bentoCompartment,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: const RememberPasswordFooter(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
