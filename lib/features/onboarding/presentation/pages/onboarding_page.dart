import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_bottom_dock.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_frame.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_slide_view.dart';

/// Clean-White Swiss Bento 4-slide `/onboarding` experience with smart story
/// auto-advance (`5.5s` live progress fill that pauses on touch/drag/reduceMotion).
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final PageController _pageController = PageController();
  final ValueNotifier<int> _pageNotifier = ValueNotifier<int>(0);
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final AnimationController _autoProgress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5500),
  );

  bool _navigating = false;
  bool _reduceMotion = false;
  bool _foreground = true;
  bool _isHolding = false;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _autoProgress.addStatusListener(_handleAutoProgressComplete);
    prewarmOnboardingSlideAssets(0);
    prewarmOnboardingSlideAssets(1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        VowlMotion.shouldReduceMotion(context);
    _syncMotion();
  }

  void _syncMotion() {
    if (_reduceMotion) {
      _ambient.stop();
      _autoProgress.stop();
      _autoProgress.value = 1.0;
      _entrance.value = 1.0;
      return;
    }
    if (_foreground && !_ambient.isAnimating) _ambient.repeat();
    if (!_entrance.isAnimating && _entrance.value == 0) _entrance.forward();
    _resumeAutoAdvanceIfEligible();
  }

  void _handleAutoProgressComplete(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (!mounted ||
        _navigating ||
        _reduceMotion ||
        !_foreground ||
        _isHolding ||
        _isDragging) {
      return;
    }
    final current = _pageNotifier.value;
    if (current < kOnboardingSlides.length - 1) {
      _goToSlide(current + 1);
    }
  }

  void _restartAutoAdvance() {
    if (_reduceMotion) {
      _autoProgress.stop();
      _autoProgress.value = 1.0;
      return;
    }
    _autoProgress.stop();
    _autoProgress.value = 0.0;
    _resumeAutoAdvanceIfEligible();
  }

  void _resumeAutoAdvanceIfEligible() {
    if (!mounted ||
        _reduceMotion ||
        !_foreground ||
        _navigating ||
        _isHolding ||
        _isDragging ||
        _autoProgress.status == AnimationStatus.completed) {
      return;
    }
    if (!_autoProgress.isAnimating) _autoProgress.forward();
  }

  void _pauseAutoAdvance() {
    if (_autoProgress.isAnimating) _autoProgress.stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_reduceMotion) return;
    if (_foreground) {
      _syncMotion();
    } else {
      _ambient.stop();
      _pauseAutoAdvance();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoProgress.removeStatusListener(_handleAutoProgressComplete);
    _autoProgress.dispose();
    _entrance.dispose();
    _ambient.dispose();
    _pageController.dispose();
    _pageNotifier.dispose();
    super.dispose();
  }

  void _goToSlide(int index) {
    final target = index.clamp(0, kOnboardingSlides.length - 1);
    prewarmOnboardingSlideAssets(target);
    if (target + 1 < kOnboardingSlides.length) {
      prewarmOnboardingSlideAssets(target + 1);
    }
    _pauseAutoAdvance();
    if (_reduceMotion) {
      _pageController.jumpToPage(target);
    } else {
      _pageController.animateToPage(
        target,
        duration: VowlMotion.medium,
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _finishToSetup() async {
    if (_navigating) return;
    _navigating = true;
    _pauseAutoAdvance();
    await OnboardingService.completeOnboarding();
    if (!mounted) return;
    AuthStatus? status;
    try {
      status = context.read<AuthBloc>().state.status;
    } catch (_) {}
    if (status == AuthStatus.authenticated) {
      context.go(AppRouter.homeRoute);
    } else {
      context.go(AppRouter.welcomeSetupRoute);
    }
  }

  Future<void> _goToLogin() async {
    if (_navigating) return;
    _navigating = true;
    _pauseAutoAdvance();
    await OnboardingService.completeOnboarding();
    if (!mounted) return;
    context.go(AppRouter.loginRoute);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(isDark: context.isDark),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_pageNotifier.value > 0) {
            _goToSlide(_pageNotifier.value - 1);
          } else {
            _finishToSetup();
          }
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: ValueListenableBuilder<int>(
              valueListenable: _pageNotifier,
              builder: (context, currentIndex, _) {
                final isLast = currentIndex >= kOnboardingSlides.length - 1;
                return Column(
                  children: [
                    OnboardingHeader(
                      currentIndex: currentIndex,
                      totalSlides: kOnboardingSlides.length,
                      autoProgress: _autoProgress,
                      isLast: isLast,
                      onSelectSlide: _goToSlide,
                      onSkip: _finishToSetup,
                    ),
                    Expanded(
                      child: Listener(
                        behavior: HitTestBehavior.translucent,
                        onPointerDown: (_) {
                          _isHolding = true;
                          _pauseAutoAdvance();
                        },
                        onPointerUp: (_) {
                          _isHolding = false;
                          _resumeAutoAdvanceIfEligible();
                        },
                        onPointerCancel: (_) {
                          _isHolding = false;
                          _resumeAutoAdvanceIfEligible();
                        },
                        child: NotificationListener<ScrollNotification>(
                          onNotification: (notification) {
                            if (notification.depth != 0) return false;
                            if (notification is ScrollStartNotification) {
                              _isDragging = true;
                              _pauseAutoAdvance();
                            } else if (notification is ScrollEndNotification) {
                              _isDragging = false;
                              _resumeAutoAdvanceIfEligible();
                            }
                            return false;
                          },
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: kOnboardingSlides.length,
                            onPageChanged: (index) {
                              _pageNotifier.value = index;
                              if (!_reduceMotion) _entrance.forward(from: 0);
                              _restartAutoAdvance();
                              prewarmOnboardingSlideAssets(index + 1);
                            },
                            itemBuilder: (context, index) => OnboardingSlideView(
                              index: index,
                              slide: kOnboardingSlides[index],
                              pageController: _pageController,
                              reduceMotion: _reduceMotion,
                              entrance: _reduceMotion
                                  ? kAlwaysCompleteAnimation
                                  : (index == currentIndex
                                        ? _entrance
                                        : kAlwaysDismissedAnimation),
                              ambient: index == currentIndex
                                  ? _ambient
                                  : kAlwaysDismissedAnimation,
                            ),
                          ),
                        ),
                      ),
                    ),
                    OnboardingBottomDock(
                      isLast: isLast,
                      onPrimary: isLast
                          ? _finishToSetup
                          : () => _goToSlide(currentIndex + 1),
                      onLogin: _goToLogin,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
