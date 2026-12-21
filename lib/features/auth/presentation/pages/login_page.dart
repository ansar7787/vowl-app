import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';
import 'package:vowl/features/auth/presentation/widgets/login_widgets.dart';

/// Clean-White Swiss Bento sign-in screen (`/login`).
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<LoginCubit>(), child: const LoginView());
  }
}

/// Main form view for [LoginPage].
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState>();
  final _passwordKey = GlobalKey<FormFieldState>();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  void _submitForm(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      TextInput.finishAutofillContext();
      context.read<LoginCubit>().logInWithCredentials();
    } else {
      triggerAuthErrorHaptic();
    }
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _onLoginStateChanged(BuildContext context, LoginState state) {
    if (state.isSuccess) {
      context.read<AuthBloc>().add(const AuthReloadUser());
      if (state.isNewUser) {
        final fbUser = sl.isRegistered<FirebaseAuth>() ? sl<FirebaseAuth>().currentUser : null;
        final authName = context.read<AuthBloc>().state.user?.displayName;
        final name = (authName != null && authName.trim().isNotEmpty)
            ? authName
            : (fbUser?.displayName ?? 'Learner');
        context.go(AppRouter.resolvePostOAuthNewUserRoute(userName: name));
      }
    }
    if (state.errorMessage != null && !state.errorMessage!.contains('cancel')) {
      triggerAuthErrorHaptic();
      CustomSnackBar.show(
        context: context,
        message: context.tr(state.errorMessage!),
        type: CustomSnackBarType.error,
      );
    }
    if (state.successMessage != null) {
      CustomSnackBar.show(
        context: context,
        message: context.tr(state.successMessage!),
        type: CustomSnackBarType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<LoginCubit, LoginState>(
          listenWhen: (p, c) =>
              p.isSuccess != c.isSuccess ||
              p.errorMessage != c.errorMessage ||
              p.successMessage != c.successMessage,
          listener: _onLoginStateChanged,
        ),
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (p, c) => p.message != c.message && c.message != null,
          listener: (context, state) {
            showAuthBlocSnackBar(context, state);
            context.read<AuthBloc>().add(const AuthClearMessage());
          },
        ),
      ],
      child: BlocBuilder<LoginCubit, LoginState>(
        buildWhen: (p, c) => p.isSubmitting != c.isSubmitting || p.isSuccess != c.isSuccess,
        builder: (context, state) {
          final isBusy = state.isSubmitting || state.isSuccess;
          final reduceMotion = VowlMotion.shouldReduceMotion(context);
          return AuthCanvasShell(
            isBusy: isBusy,
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: isBusy
                  ? AuthLoadingCoverCard(
                      key: const ValueKey('login_loading_cover'),
                      title: context.tr('auth.signing_in_overlay', fallback: 'Signing you in...'),
                      statusSteps: [
                        context.tr('auth.step_connecting_account', fallback: 'Connecting your account'),
                        context.tr('auth.syncing_workspace', fallback: 'Syncing your Vowl progress'),
                        context.tr('auth.step_opening_workspace', fallback: 'Opening your workspace'),
                      ],
                    )
                  : AutofillGroup(
                      key: const ValueKey('login_form'),
              child: Form(
                key: _formKey,
                child: VowlBentoCard(
                  padding: EdgeInsets.zero,
                  borderRadius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthBrandCardHeader(
                        title: 'Vowl',
                        subtitle: context.tr(
                          'auth.login_swiss_subtitle',
                          fallback: 'Sync streaks and lessons',
                        ),
                        trailing: AuthModeSegmentSwitcher(
                          isLoginActive: true,
                          onSelectLogin: () {},
                          onSelectSignUp: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            GoRouter.maybeOf(context)?.push(AppRouter.signupRoute);
                          },
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: context.tokens.border),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const GoogleLoginButton(),
                            const SizedBox(height: 14),
                            AuthHairlineDivider(
                              label: context.tr('auth.or_short', fallback: 'Or'),
                            ),
                            const SizedBox(height: 14),
                            LoginEmailInput(
                              fieldKey: _emailKey,
                              focusNode: _emailFocus,
                              onSubmitted: () => _passwordFocus.requestFocus(),
                            ),
                            const SizedBox(height: 14),
                            LoginPasswordInput(
                              fieldKey: _passwordKey,
                              focusNode: _passwordFocus,
                              onForgotTap: () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                GoRouter.maybeOf(context)?.push(AppRouter.forgotPasswordRoute);
                              },
                              onSubmitted: () => _submitForm(context),
                            ),
                            const SizedBox(height: 12),
                            LoginButton(onPressed: () => _submitForm(context)),
                          ],
                        ),
                      ),
                      ],
                    ),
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
