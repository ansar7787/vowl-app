import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/auth_verification_helper.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Clean-White Swiss Bento initial routing gatekeeper.
///
/// Holds the native splash until authentication state resolves (with a 2.5s
/// offline/cached-credential failsafe) and routes seamlessly via [AppRouter].
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  bool _hasNavigated = false;
  Timer? _failsafeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkNavigation();
    });

    // Offline / cold-start failsafe so boot never stalls on delayed Firestore.
    _failsafeTimer = Timer(const Duration(milliseconds: 2500), () {
      if (!mounted || _hasNavigated) return;
      _forceFallbackNavigation();
    });
  }

  @override
  void dispose() {
    _failsafeTimer?.cancel();
    super.dispose();
  }

  Future<void> _forceFallbackNavigation() async {
    if (_hasNavigated) return;
    _hasNavigated = true;
    _failsafeTimer?.cancel();
    FlutterNativeSplash.remove();

    final authBloc = context.read<AuthBloc>();
    if (authBloc.state.status == AuthStatus.authenticated) {
      context.go(AppRouter.homeRoute);
      return;
    }

    final currentUser = di.sl<firebase_auth.FirebaseAuth>().currentUser;
    if (currentUser != null) {
      try {
        final cached = await di.sl<AuthLocalDataSource>().getCachedUser();
        if (cached != null && cached.id == currentUser.uid) {
          authBloc.add(
            AuthUserChanged(
              cached.copyWith(
                isEmailVerified:
                    currentUser.emailVerified || cached.isEmailVerified,
              ),
            ),
          );
        } else {
          UserModel? authoritativeUser;
          try {
            final doc = await FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid)
                .get()
                .timeout(const Duration(seconds: 2));
            if (doc.exists && doc.data() != null) {
              final parsed = UserModel.fromMap(doc.data()!, doc.id);
              authoritativeUser = parsed.copyWith(
                isEmailVerified:
                    AuthVerificationHelper.isVerifiedUser(currentUser) ||
                    parsed.isEmailVerified,
              );
              await di.sl<AuthLocalDataSource>().cacheUser(authoritativeUser);
            }
          } catch (_) {}

          authBloc.add(
            AuthUserChanged(
              authoritativeUser ??
                  UserModel(
                    id: currentUser.uid,
                    email: currentUser.email ?? '',
                    displayName: currentUser.displayName,
                    photoUrl: currentUser.photoURL,
                    isEmailVerified: AuthVerificationHelper.isVerifiedUser(
                      currentUser,
                    ),
                    hasCompletedWelcomeSetup:
                        WelcomeSetupService.isReturningAccountTimestamps(
                          creationTime: currentUser.metadata.creationTime,
                          lastSignInTime: currentUser.metadata.lastSignInTime,
                        ),
                    dailyXpHistory: const {},
                    recentActivities: const [],
                  ),
            ),
          );
        }
      } catch (_) {
        authBloc.add(const AuthRefreshUser());
      }
      if (mounted) {
        context.go(AppRouter.homeRoute);
      }
      return;
    }

    authBloc.add(const AuthUserChanged(null));
    if (mounted) {
      context.go(AppRouter.homeRoute);
    }
  }

  void _checkNavigation() {
    if (_hasNavigated) return;
    final authState = context.read<AuthBloc>().state;
    if (authState.status == AuthStatus.unknown) return;

    _hasNavigated = true;
    _failsafeTimer?.cancel();
    FlutterNativeSplash.remove();
    context.go(AppRouter.homeRoute);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final textTheme = Theme.of(context).textTheme;
    final splashLogoAsset = isDark
        ? 'assets/images/vowl_splash_logo_dark.png'
        : 'assets/images/vowl_splash_logo.png';
    final spinnerColor = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodePx = (240 * dpr).round().clamp(240, 960);

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status != AuthStatus.unknown) {
          _checkNavigation();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.systemUiOverlayStyle(isDark: isDark),
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    splashLogoAsset,
                    width: 240,
                    height: 240,
                    cacheWidth: decodePx,
                    cacheHeight: decodePx,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.indigo500
                            : AppColors.indigo600,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: tokens.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'V',
                        style: textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
