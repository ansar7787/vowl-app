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
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/bloc/signup_cubit.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';
import 'package:vowl/features/auth/presentation/widgets/login_widgets.dart';
import 'package:vowl/features/auth/presentation/widgets/signup_consent_banner.dart';
import 'package:vowl/features/auth/presentation/widgets/signup_widgets.dart';

/// Clean-White Swiss Bento registration & onboarding conversion screen (`/signup`).
class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final cubit = sl<SignUpCubit>();
            final cachedNick = PreAuthOnboardingCache.userNicknameCached?.trim();
            if (cachedNick != null && cachedNick.isNotEmpty) {
              cubit.nameChanged(cachedNick);
            }
            return cubit;
          },
        ),
        BlocProvider(create: (_) => sl<LoginCubit>()),
      ],
      child: const SignUpView(),
    );
  }
}

/// Main registration view for [SignUpPage].
class SignUpView extends StatefulWidget {
  const SignUpView({super.key});

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey<FormFieldState>();
  final _emailKey = GlobalKey<FormFieldState>();
  final _passwordKey = GlobalKey<FormFieldState>();
  final _legalKey = GlobalKey<FormFieldState<bool>>();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  void _submitForm(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      TextInput.finishAutofillContext();
      context.read<SignUpCubit>().signUp();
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
    _nameFocus.dispose();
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
      CustomSnackBar.show(context: context, message: context.tr(state.errorMessage!), type: CustomSnackBarType.error);
    }
    if (state.successMessage != null) {
      CustomSnackBar.show(context: context, message: context.tr(state.successMessage!), type: CustomSnackBarType.success);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<SignUpCubit, SignUpState>(
          listenWhen: (p, c) => p.isSuccess != c.isSuccess || p.errorMessage != c.errorMessage,
          listener: (context, state) {
            if (state.isSuccess) context.read<AuthBloc>().add(const AuthReloadUser());
            if (state.errorMessage != null && !state.errorMessage!.contains('cancel')) {
              triggerAuthErrorHaptic();
              CustomSnackBar.show(context: context, message: context.tr(state.errorMessage!), type: CustomSnackBarType.error);
            }
          },
        ),
        BlocListener<LoginCubit, LoginState>(
          listenWhen: (p, c) =>
              p.isSuccess != c.isSuccess || p.errorMessage != c.errorMessage || p.successMessage != c.successMessage,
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
      child: Builder(
        builder: (context) {
          final isSignUpBusy =
              context.select((SignUpCubit c) => c.state.isSubmitting || c.state.isSuccess);
          final isGoogleBusy =
              context.select((LoginCubit c) => c.state.isSubmitting || c.state.isSuccess);
          final isBusy = isSignUpBusy || isGoogleBusy;
          final reduceMotion = VowlMotion.shouldReduceMotion(context);
          final router = GoRouter.maybeOf(context);
          final shouldReturnToVault =
              !(router?.canPop() ?? false) && PreAuthOnboardingCache.hasPendingSyncData;

          return AuthCanvasShell(
            isBusy: isBusy,
            onSystemBack: shouldReturnToVault
                ? () => router?.go(AppRouter.saveProgressRoute)
                : null,
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: isBusy
                  ? AuthLoadingCoverCard(
                      key: const ValueKey('signup_loading_cover'),
                      title: isSignUpBusy
                          ? context.tr('auth.creating_account_overlay', fallback: 'Creating your account...')
                          : context.tr('auth.signing_in_overlay', fallback: 'Signing you in...'),
                      statusSteps: isSignUpBusy
                          ? [
                              context.tr('auth.step_creating_profile', fallback: 'Setting up your profile'),
                              context.tr('auth.step_saving_buddy', fallback: 'Saving your buddy & coins'),
                              context.tr('auth.step_preparing_lessons', fallback: 'Preparing your Day-1 lessons'),
                            ]
                          : [
                              context.tr('auth.step_connecting_account', fallback: 'Connecting your account'),
                              context.tr('auth.syncing_workspace', fallback: 'Syncing your Vowl progress'),
                              context.tr('auth.step_opening_workspace', fallback: 'Opening your workspace'),
                            ],
                    )
                  : AutofillGroup(
                      key: const ValueKey('signup_form'),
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
                          'auth.signup_swiss_subtitle',
                          fallback: 'Save streaks and progress',
                        ),
                        trailing: AuthModeSegmentSwitcher(
                          isLoginActive: false,
                          onSelectLogin: () => _navigateToLogin(context),
                          onSelectSignUp: () {},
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
                            AuthHairlineDivider(label: context.tr('auth.or_short', fallback: 'Or')),
                            const SizedBox(height: 14),
                            SignUpNameInput(
                              fieldKey: _nameKey,
                              focusNode: _nameFocus,
                              onSubmitted: () => _emailFocus.requestFocus(),
                            ),
                            const SizedBox(height: 14),
                            SignUpEmailInput(
                              fieldKey: _emailKey,
                              focusNode: _emailFocus,
                              onSubmitted: () => _passwordFocus.requestFocus(),
                            ),
                            const SizedBox(height: 14),
                            SignUpPasswordInput(
                              fieldKey: _passwordKey,
                              focusNode: _passwordFocus,
                              onSubmitted: () => _submitForm(context),
                            ),
                            const SizedBox(height: 14),
                            SignUpLegalConsentTile(fieldKey: _legalKey),
                            const SizedBox(height: 16),
                            SignUpButton(onPressed: () => _submitForm(context)),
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
