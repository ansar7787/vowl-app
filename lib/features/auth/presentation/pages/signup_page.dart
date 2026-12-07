import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/holographic_card.dart';
import 'package:vowl/core/presentation/widgets/loading_overlay.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/signup_cubit.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';
import 'package:vowl/features/auth/presentation/widgets/signup_widgets.dart';
import 'package:vowl/features/auth/presentation/widgets/login_widgets.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';

/// Screen providing user account registration options.
class SignUpPage extends StatelessWidget {
  /// Creates a [SignUpPage] widget.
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

/// Main registration form view for the [SignUpPage].
class SignUpView extends StatefulWidget {
  /// Creates a [SignUpView] widget.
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

  final ValueNotifier<int> _nameShake = ValueNotifier(0);
  final ValueNotifier<int> _emailShake = ValueNotifier(0);
  final ValueNotifier<int> _passwordShake = ValueNotifier(0);
  final ValueNotifier<int> _legalShake = ValueNotifier(0);
  final ValueNotifier<bool> _acceptedLegal = ValueNotifier(false);

  void _submitForm(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      TextInput.finishAutofillContext();
      context.read<SignUpCubit>().signUp();
    } else {
      try {
        Haptics.vibrate(HapticsType.error);
      } catch (_) {}
      if (!(_nameKey.currentState?.validate() ?? true)) {
        _nameShake.value++;
      }
      if (!(_emailKey.currentState?.validate() ?? true)) {
        _emailShake.value++;
      }
      if (!(_passwordKey.currentState?.validate() ?? true)) {
        _passwordShake.value++;
      }
      if (!(_legalKey.currentState?.validate() ?? true)) {
        _legalShake.value++;
      }
    }
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _nameShake.dispose();
    _emailShake.dispose();
    _passwordShake.dispose();
    _legalShake.dispose();
    _acceptedLegal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<SignUpCubit, SignUpState>(
          listenWhen: (previous, current) =>
              previous.isSuccess != current.isSuccess ||
              previous.errorMessage != current.errorMessage,
          listener: (context, state) {
            if (state.isSuccess) {
              context.read<AuthBloc>().add(const AuthReloadUser());
              // Do nothing. We rely on GoRouter's automatic redirect (refreshListenable)
              // which evaluates _redirect in app_router.dart when AuthBloc completes its
              // backend synchronization. This ensures the LoadingOverlay remains perfectly
              // visible without flashing any intermediate UI during the transition.
            }
            if (state.errorMessage != null) {
              // 10/10 UX: Intentionally mute the error if the user cancelled the flow.
              if (!state.errorMessage!.contains('cancel')) {
                _showSnackBar(
                  context,
                  state.errorMessage!,
                  CustomSnackBarType.error,
                );
              }
            }
          },
        ),
        BlocListener<LoginCubit, LoginState>(
          listenWhen: (previous, current) =>
              previous.isSuccess != current.isSuccess ||
              previous.errorMessage != current.errorMessage ||
              previous.successMessage != current.successMessage,
          listener: (context, state) {
            if (state.isSuccess) {
              context.read<AuthBloc>().add(const AuthReloadUser());
              if (state.isNewUser) {
                final user = sl.isRegistered<FirebaseAuth>()
                    ? sl<FirebaseAuth>().currentUser
                    : null;
                final authName = context
                    .read<AuthBloc>()
                    .state
                    .user
                    ?.displayName;
                final name = (authName != null && authName.trim().isNotEmpty)
                    ? authName
                    : (user?.displayName ?? 'Learner');
                context.go(
                  AppRouter.resolvePostOAuthNewUserRoute(userName: name),
                );
              }
            }
            if (state.errorMessage != null) {
              // 10/10 UX: Intentionally mute the error if the user cancelled the flow.
              if (!state.errorMessage!.contains('cancel')) {
                _showSnackBar(
                  context,
                  state.errorMessage!,
                  CustomSnackBarType.error,
                );
              }
            }
            if (state.successMessage != null) {
              _showSnackBar(
                context,
                state.successMessage!,
                CustomSnackBarType.success,
              );
            }
          },
        ),
        // Added for parity with LoginPage's equivalent listener — AuthBloc
        // can independently emit a message (e.g. the new
        // AuthStreamErrorOccurred → 'auth.stream_error' path), and this
        // page previously had no way to surface that while the user was
        // still on the sign-up screen.
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              previous.message != current.message && current.message != null,
          listener: (context, state) {
            _showSnackBar(context, state.message!, CustomSnackBarType.success);
          },
        ),
      ],
      // Theme changes trigger rebuilds automatically via MaterialApp
      child: Builder(
        builder: (context) {
          final bgColor = Theme.of(context).scaffoldBackgroundColor;

          final signUpSubmitting = context.select(
            (SignUpCubit c) => c.state.isSubmitting,
          );
          final signUpSuccess = context.select(
            (SignUpCubit c) => c.state.isSuccess,
          );

          final loginSubmitting = context.select(
            (LoginCubit c) => c.state.isSubmitting,
          );
          final loginSuccess = context.select(
            (LoginCubit c) => c.state.isSuccess,
          );

          final isLoading =
              signUpSubmitting ||
              signUpSuccess ||
              loginSubmitting ||
              loginSuccess;

          final contrastColor = MeshGradientBackground.getContrastColor(
            context,
          );
          final secondaryColor = contrastColor.withValues(alpha: 0.6);

          return LoadingOverlay(
            isLoading: isLoading,
            message: context.tr(
              'auth.preparing_journey',
              fallback: 'Creating your account...',
            ),
            child: PopScope(
              canPop: !isLoading,
              child: GestureDetector(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: Scaffold(
                  backgroundColor: bgColor,
                  resizeToAvoidBottomInset: false,
                  body: Stack(
                    children: [
                      const MeshGradientBackground(),
                      SafeArea(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.only(
                                bottom:
                                    MediaQuery.of(context).viewInsets.bottom +
                                    20.h,
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppSpacing.spacious,
                                    vertical: 10.h,
                                  ),
                                  child: AutofillGroup(
                                    child: Form(
                                      key: _formKey,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          AuthBrandHeader(
                                            title: context.tr(
                                              'auth.create_account_title',
                                              fallback:
                                                  'Create your free Vowl account',
                                            ),
                                          ),
                                          if (PreAuthOnboardingCache
                                              .hasPendingSyncData) ...[
                                            SizedBox(height: 14.h),
                                            _SaveHatchedBuddyBanner(),
                                          ],
                                          SizedBox(height: 20.h),
                                          HolographicCard(
                                            borderRadius: 28,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                ValueListenableBuilder<int>(
                                                  valueListenable: _nameShake,
                                                  builder:
                                                      (
                                                        context,
                                                        shakeCount,
                                                        child,
                                                      ) {
                                                        return ShakeableWrapper(
                                                          shakeCount:
                                                              shakeCount,
                                                          child: child!,
                                                        );
                                                      },
                                                  child: SignUpNameInput(
                                                    fieldKey: _nameKey,
                                                    focusNode: _nameFocus,
                                                    onSubmitted: () =>
                                                        _emailFocus
                                                            .requestFocus(),
                                                  ),
                                                ),
                                                SizedBox(height: 16.h),
                                                ValueListenableBuilder<int>(
                                                  valueListenable: _emailShake,
                                                  builder:
                                                      (
                                                        context,
                                                        shakeCount,
                                                        child,
                                                      ) {
                                                        return ShakeableWrapper(
                                                          shakeCount:
                                                              shakeCount,
                                                          child: child!,
                                                        );
                                                      },
                                                  child: SignUpEmailInput(
                                                    fieldKey: _emailKey,
                                                    focusNode: _emailFocus,
                                                    onSubmitted: () =>
                                                        _passwordFocus
                                                            .requestFocus(),
                                                  ),
                                                ),
                                                SizedBox(height: 16.h),
                                                ValueListenableBuilder<int>(
                                                  valueListenable:
                                                      _passwordShake,
                                                  builder:
                                                      (
                                                        context,
                                                        shakeCount,
                                                        child,
                                                      ) {
                                                        return ShakeableWrapper(
                                                          shakeCount:
                                                              shakeCount,
                                                          child: child!,
                                                        );
                                                      },
                                                  child: SignUpPasswordInput(
                                                    fieldKey: _passwordKey,
                                                    focusNode: _passwordFocus,
                                                    onSubmitted: () =>
                                                        _submitForm(context),
                                                  ),
                                                ),
                                                SizedBox(height: 24.h),
                                                ValueListenableBuilder<int>(
                                                  valueListenable: _legalShake,
                                                  builder:
                                                      (
                                                        context,
                                                        shakeCount,
                                                        child,
                                                      ) {
                                                        return ShakeableWrapper(
                                                          shakeCount:
                                                              shakeCount,
                                                          child: child!,
                                                        );
                                                      },
                                                  child: FormField<bool>(
                                                    key: _legalKey,
                                                    initialValue: false,
                                                    validator: (value) {
                                                      if (value != true) {
                                                        return context.tr(
                                                          'auth.legal_consent_required',
                                                          fallback:
                                                              'You must agree to the Terms & Privacy Policy',
                                                        );
                                                      }
                                                      return null;
                                                    },
                                                    builder: (state) {
                                                      final isDark =
                                                          Theme.of(
                                                            context,
                                                          ).brightness ==
                                                          Brightness.dark;
                                                      return Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Row(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              SizedBox(
                                                                width: 24.r,
                                                                height: 24.r,
                                                                child: Checkbox(
                                                                  value: state
                                                                      .value,
                                                                  onChanged: (val) {
                                                                    state
                                                                        .didChange(
                                                                          val,
                                                                        );
                                                                    _acceptedLegal
                                                                            .value =
                                                                        val ??
                                                                        false;
                                                                  },
                                                                  activeColor:
                                                                      const Color(
                                                                        0xFF6366F1,
                                                                      ),
                                                                  shape: RoundedRectangleBorder(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          6.r,
                                                                        ),
                                                                  ),
                                                                  side: BorderSide(
                                                                    color:
                                                                        state
                                                                            .hasError
                                                                        ? Colors
                                                                              .red
                                                                        : (isDark
                                                                              ? Colors.white54
                                                                              : Colors.black54),
                                                                  ),
                                                                ),
                                                              ),
                                                              SizedBox(
                                                                width: 12.w,
                                                              ),
                                                              Expanded(
                                                                child: GestureDetector(
                                                                  onTap: () {
                                                                    state.didChange(
                                                                      !(state.value ??
                                                                          false),
                                                                    );
                                                                    _acceptedLegal
                                                                            .value =
                                                                        state
                                                                            .value ??
                                                                        false;
                                                                  },
                                                                  child: Text.rich(
                                                                    TextSpan(
                                                                      children: [
                                                                        TextSpan(
                                                                          text:
                                                                              '${context.tr('auth.i_agree_to', fallback: 'I agree to the')} ',
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'Outfit',
                                                                            color:
                                                                                isDark
                                                                                ? Colors.white70
                                                                                : Colors.black87,
                                                                            fontSize:
                                                                                14.sp,
                                                                          ),
                                                                        ),
                                                                        TextSpan(
                                                                          text: context.tr(
                                                                            'auth.terms_of_service',
                                                                            fallback:
                                                                                'Terms of Service',
                                                                          ),
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'Outfit',
                                                                            color:
                                                                                isDark
                                                                                ? AppColors.indigo400
                                                                                : AppColors.indigo500,
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                            fontSize:
                                                                                14.sp,
                                                                          ),
                                                                          recognizer: TapGestureRecognizer()
                                                                            ..onTap = () async {
                                                                              FocusManager.instance.primaryFocus?.unfocus();
                                                                              final url = Uri.parse(
                                                                                AppUrls.termsOfService,
                                                                              );
                                                                              if (await canLaunchUrl(
                                                                                url,
                                                                              )) {
                                                                                await launchUrl(
                                                                                  url,
                                                                                  mode: LaunchMode.externalApplication,
                                                                                );
                                                                              }
                                                                            },
                                                                        ),
                                                                        TextSpan(
                                                                          text:
                                                                              ' ${context.tr('auth.and', fallback: 'and')} ',
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'Outfit',
                                                                            color:
                                                                                isDark
                                                                                ? Colors.white70
                                                                                : Colors.black87,
                                                                            fontSize:
                                                                                14.sp,
                                                                          ),
                                                                        ),
                                                                        TextSpan(
                                                                          text: context.tr(
                                                                            'auth.privacy_policy',
                                                                            fallback:
                                                                                'Privacy Policy',
                                                                          ),
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'Outfit',
                                                                            color:
                                                                                isDark
                                                                                ? AppColors.indigo400
                                                                                : AppColors.indigo500,
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                            fontSize:
                                                                                14.sp,
                                                                          ),
                                                                          recognizer: TapGestureRecognizer()
                                                                            ..onTap = () async {
                                                                              FocusManager.instance.primaryFocus?.unfocus();
                                                                              final url = Uri.parse(
                                                                                AppUrls.privacyPolicy,
                                                                              );
                                                                              if (await canLaunchUrl(
                                                                                url,
                                                                              )) {
                                                                                await launchUrl(
                                                                                  url,
                                                                                  mode: LaunchMode.externalApplication,
                                                                                );
                                                                              }
                                                                            },
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          if (state
                                                              .hasError) ...[
                                                            SizedBox(
                                                              height: 8.h,
                                                            ),
                                                            Text(
                                                              state.errorText!,
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    'Outfit',
                                                                color:
                                                                    Colors.red,
                                                                fontSize: 12.sp,
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                ),
                                                SizedBox(height: 32.h),
                                                SignUpButton(
                                                  onPressed: () =>
                                                      _submitForm(context),
                                                ),
                                                SizedBox(height: 16.h),
                                                const GoogleLoginButton(),
                                              ],
                                            ),
                                          ),
                                          SizedBox(height: 16.h),
                                          Wrap(
                                            alignment: WrapAlignment.center,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                context.tr(
                                                  'auth.have_account_prompt',
                                                  fallback:
                                                      'Already have an account?',
                                                ),
                                                softWrap: true,
                                                style: TextStyle(
                                                  fontFamily: 'Outfit',
                                                  color: secondaryColor,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              TextButton(
                                                onPressed: () {
                                                  FocusManager
                                                      .instance
                                                      .primaryFocus
                                                      ?.unfocus();
                                                  if (context.canPop()) {
                                                    context.pop();
                                                  } else {
                                                    context.go(
                                                      AppRouter.loginRoute,
                                                    );
                                                  }
                                                },
                                                style: TextButton.styleFrom(
                                                  minimumSize: const Size(
                                                    48,
                                                    48,
                                                  ),
                                                  splashFactory:
                                                      NoSplash.splashFactory,
                                                  overlayColor:
                                                      Colors.transparent,
                                                ),
                                                child: Text(
                                                  context.tr(
                                                    'auth.login',
                                                    fallback: 'Log In',
                                                  ),
                                                  style: TextStyle(
                                                    fontFamily: 'Outfit',
                                                    color:
                                                        Theme.of(
                                                              context,
                                                            ).brightness ==
                                                            Brightness.dark
                                                        ? AppColors.indigo400
                                                        : AppColors.indigo500,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 24.h),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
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

  void _showSnackBar(
    BuildContext context,
    String message,
    CustomSnackBarType type,
  ) {
    CustomSnackBar.show(
      context: context,
      message: context.tr(message),
      type: type,
    );
  }
}

class _SaveHatchedBuddyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mascotId = VowlAssets.resolveMascotKey(
      PreAuthOnboardingCache.matchedMascotIdCached,
    );
    final buddyName = VowlAssets.resolveBuddyDisplayName(
      mascotId,
      customNickname: PreAuthOnboardingCache.buddyNicknameCached,
      context: context,
    );
    final cachedTier = PreAuthOnboardingCache.skillTierCached;
    final tierLabel = cachedTier != null
        ? context.tr(
            'tiers.${cachedTier.id}',
            fallback: cachedTier.displayLabel,
          )
        : context.tr('tiers.beginner', fallback: 'Beginner');
    final levelBadgeText = context.tr(
      'hatching.tier_badge',
      fallback: '$tierLabel Level',
      args: [tierLabel],
    );
    final coins = PreAuthOnboardingCache.starterCoinsCached;

    return GlassTile(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      borderRadius: BorderRadius.circular(20.r),
      child: Row(
        children: [
          BuddyAvatar(buddyKey: mascotId, emotion: 'happy', size: 46.r),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.tr(
                    'auth.save_buddy_title',
                    fallback: 'Save $buddyName & your progress!',
                    args: [buddyName],
                  ),
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
                SizedBox(height: 5.h),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6.w,
                  runSpacing: 4.h,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: AppColors.indigo500.withValues(alpha: 0.14),
                        border: Border.all(
                          color: AppColors.indigo500.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        levelBadgeText,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.indigo400
                              : AppColors.indigo600,
                        ),
                      ),
                    ),
                    if (coins > 0)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: AppColors.amber400.withValues(alpha: 0.16),
                          border: Border.all(
                            color: AppColors.amber400.withValues(alpha: 0.36),
                          ),
                        ),
                        child: Semantics(
                          label: '$coins Starter Coins',
                          excludeSemantics: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  context.tr(
                                    'hatching.starter_gift_badge',
                                    fallback: 'Starter $coins',
                                    args: ['$coins'],
                                  ),
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppColors.amber400
                                        : AppColors.amber600,
                                  ),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Icon(
                                LucideIcons.coins,
                                size: 12.5.r,
                                color: isDark
                                    ? AppColors.gold
                                    : AppColors.amber600,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
