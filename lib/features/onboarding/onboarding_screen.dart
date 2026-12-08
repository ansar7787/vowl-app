import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

import 'onboarding_illustrations.dart';

/// Four-slide production onboarding experience.
///
/// Features:
/// - Story-style segmented auto-progress header that auto-advances slides when
///   the user is idle and pauses smoothly on touch, drag, or backgrounding.
/// - Compact, softly framed SVG illustration showcase with parallax & tap bounce.
/// - Unified 3-column Feature Highlight Bento Card (non-button editorial layout).
/// - Primary brand Indigo CTA dock with optional quick Log In link.
/// - Driven by [ValueNotifier] and dedicated [AnimationController]s (zero `setState`).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onSkip,
    required this.onGetStarted,
    this.onLogin,
  });

  /// Called when the user taps Skip or navigates back from the first slide.
  final VoidCallback onSkip;

  /// Called when the user taps Get Started on the final slide.
  final VoidCallback onGetStarted;

  /// Optional callback for the quick Log In link.
  final VoidCallback? onLogin;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

// ── content ────────────────────────────────────────────────────────────────

class _Feature {
  const _Feature(this.icon, this.titleKey, this.title);
  final IconData icon;
  final String titleKey;
  final String title;
}

class _Slide {
  const _Slide({
    required this.headlineKey,
    required this.headline,
    required this.subtitleKey,
    required this.subtitle,
    required this.features,
  });
  final String headlineKey, headline, subtitleKey, subtitle;
  final List<_Feature> features;

  /// Signature Vowl primary Indigo brand gradient.
  List<Color> get buttonGradient => const [
    AppColors.indigo500,
    AppColors.indigo600,
  ];

  /// Brand accent for interactive elements and highlights.
  Color get ink => AppColors.indigo500;
}

const _slides = <_Slide>[
  _Slide(
    headlineKey: 'onboarding.slide1_headline',
    headline: 'Speak & Play English',
    subtitleKey: 'onboarding.slide1_subtitle',
    subtitle:
        'Practice speaking, listening, and word puzzles across 100 guided games.',
    features: [
      _Feature(Icons.mic_rounded, 'onboarding.slide1_f1', 'Voice\nPractice'),
      _Feature(
        Icons.extension_rounded,
        'onboarding.slide1_f2',
        'Word\nPuzzles',
      ),
      _Feature(Icons.public_rounded, 'onboarding.slide1_f3', 'US & UK\nVoices'),
    ],
  ),
  _Slide(
    headlineKey: 'onboarding.slide2_headline',
    headline: 'Translate & Learn',
    subtitleKey: 'onboarding.slide2_subtitle',
    subtitle:
        'Translate 50+ languages offline and practice 10 new words every day.',
    features: [
      _Feature(
        Icons.translate_rounded,
        'onboarding.slide2_f1',
        'Offline\nTranslate',
      ),
      _Feature(
        Icons.auto_stories_rounded,
        'onboarding.slide2_f2',
        'Daily 10\nWords',
      ),
      _Feature(
        Icons.public_off_rounded,
        'onboarding.slide2_f3',
        'Works\nOffline',
      ),
    ],
  ),
  _Slide(
    headlineKey: 'onboarding.slide3_headline',
    headline: 'Build a Daily Habit',
    subtitleKey: 'onboarding.slide3_subtitle',
    subtitle:
        'Save your streak with shields, dress up your buddy, and review past words.',
    features: [
      _Feature(
        Icons.shield_rounded,
        'onboarding.slide3_f1',
        'Streak\nShields',
      ),
      _Feature(
        Icons.checkroom_rounded,
        'onboarding.slide3_f2',
        'Outfits\n& Badges',
      ),
      _Feature(
        Icons.autorenew_rounded,
        'onboarding.slide3_f3',
        'Word\nReview',
      ),
    ],
  ),
  _Slide(
    headlineKey: 'onboarding.slide4_headline',
    headline: 'Play 1v1 Duels',
    subtitleKey: 'onboarding.slide4_subtitle',
    subtitle:
        'Face real players in timed 1v1 word rounds to climb ranks and win coins.',
    features: [
      _Feature(
        Icons.sports_esports_rounded,
        'onboarding.slide4_f1',
        'Live 1v1\nMatches',
      ),
      _Feature(
        Icons.timer_rounded,
        'onboarding.slide4_f2',
        'Timed\nRounds',
      ),
      _Feature(
        Icons.emoji_events_rounded,
        'onboarding.slide4_f3',
        'Ranks\n& Coins',
      ),
    ],
  ),
];

// ── screen state ───────────────────────────────────────────────────────────

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const Duration _autoAdvanceDuration = Duration(milliseconds: 4800);

  final _pages = PageController();

  /// One-shot entrance for the active slide + shared ambient loop + auto-swipe timer.
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final _autoProgress = AnimationController(
    vsync: this,
    duration: _autoAdvanceDuration,
  );

  /// Drives reactive UI updates without `setState`.
  final ValueNotifier<int> _pageNotifier = ValueNotifier<int>(0);

  bool _animating = false; // guards rapid Continue / segment taps
  bool _leaving = false; // guards double navigation
  bool _reduceMotion = false;
  bool _wasReduced = false;
  bool _foreground = true;
  bool _isHolding = false;
  bool _isDragging = false;
  Timer? _leaveTimer;

  static const List<List<String>> _slideLayers = [
    [
      'assets/illustrations/onb_speech_base.svg',
      'assets/illustrations/onb_speech_mic.svg',
      'assets/illustrations/onb_speech_bubbleA.svg',
      'assets/illustrations/onb_speech_bubbleB.svg',
      'assets/illustrations/onb_speech_puzzle.svg',
      'assets/illustrations/onb_speech_tile.svg',
    ],
    [
      'assets/illustrations/onb_scan_base.svg',
      'assets/illustrations/onb_scan_phone.svg',
      'assets/illustrations/onb_scan_book.svg',
      'assets/illustrations/onb_scan_cardPlant.svg',
      'assets/illustrations/onb_scan_chipOffline.svg',
      'assets/illustrations/onb_scan_chipLangs.svg',
    ],
    [
      'assets/illustrations/onb_rewards_base.svg',
      'assets/illustrations/onb_rewards_album.svg',
      'assets/illustrations/onb_rewards_hat.svg',
      'assets/illustrations/onb_rewards_glasses.svg',
      'assets/illustrations/onb_rewards_medal.svg',
      'assets/illustrations/onb_rewards_gift.svg',
    ],
    [
      'assets/illustrations/duel_base.svg',
      'assets/illustrations/duel_cardA.svg',
      'assets/illustrations/duel_cardB.svg',
      'assets/illustrations/duel_trophy.svg',
      'assets/illustrations/duel_vs.svg',
      'assets/illustrations/duel_bubbleA.svg',
      'assets/illustrations/duel_bubbleB.svg',
      'assets/illustrations/duel_timer.svg',
    ],
  ];

  final Set<int> _warmedSlides = {};

  void _preWarmSlide(int index) {
    if (index < 0 ||
        index >= _slideLayers.length ||
        _warmedSlides.contains(index)) {
      return;
    }
    _warmedSlides.add(index);
    for (final path in _slideLayers[index]) {
      try {
        final loader = SvgAssetLoader(path);
        vg.loadPicture(loader, null, onError: (e, stack) {});
      } catch (_) {}
    }
    if (index == 0 && mounted) {
      try {
        precacheImage(const AssetImage(kVowlLogo), context);
      } catch (_) {}
    }
    if (index == 3 && mounted) {
      try {
        precacheImage(const AssetImage(kVowlLogo), context);
      } catch (_) {}
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _autoProgress.addStatusListener(_handleAutoProgressStatus);
    _preWarmSlide(0);
    _preWarmSlide(1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        VowlMotion.shouldReduceMotion(context);
    _syncMotion();
    _preWarmSlide(0);
    _preWarmSlide(1);
  }

  void _handleAutoProgressStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (!mounted ||
        _leaving ||
        _reduceMotion ||
        !_foreground ||
        _isHolding ||
        _isDragging) {
      return;
    }

    final current = _pageNotifier.value;
    if (current < _slides.length - 1) {
      _goTo(current + 1);
    }
    // On the final slide, stay gracefully at 100% so the user taps Get Started.
  }

  void _syncMotion() {
    if (_reduceMotion) {
      _wasReduced = true;
      _ambient.stop();
      _autoProgress.stop();
      _autoProgress.value = 1.0;
      _entrance.value = 1.0;
      return;
    }
    if (_wasReduced) {
      _wasReduced = false;
      _autoProgress.value = 0.0;
    }
    if (_foreground && !_ambient.isAnimating) _ambient.repeat();
    if (!_entrance.isAnimating && _entrance.value == 0) _entrance.forward();
    _resumeAutoAdvanceIfEligible();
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
        _leaving ||
        _isHolding ||
        _isDragging) {
      return;
    }
    if (_autoProgress.status == AnimationStatus.completed) return;
    if (!_autoProgress.isAnimating) {
      _autoProgress.forward();
    }
  }

  void _pauseAutoAdvance() {
    if (_autoProgress.isAnimating) {
      _autoProgress.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _syncMotion();
    } else {
      _ambient.stop(); // no ticking while backgrounded
      _pauseAutoAdvance();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _leaveTimer?.cancel();
    _autoProgress.removeStatusListener(_handleAutoProgressStatus);
    _autoProgress.dispose();
    _pages.dispose();
    _entrance.dispose();
    _ambient.dispose();
    _pageNotifier.dispose();
    super.dispose();
  }

  void _onPageChanged(int i) {
    _pageNotifier.value = i;
    HapticFeedback.selectionClick();
    if (!_reduceMotion) _entrance.forward(from: 0);
    _restartAutoAdvance();
    _preWarmSlide(i + 1);
  }

  Future<void> _goTo(int page) async {
    if (_animating || page < 0 || page >= _slides.length) return;
    if (page == _pageNotifier.value) return;
    _animating = true;
    _pauseAutoAdvance();
    try {
      await _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeInOutCubic,
      );
    } finally {
      _animating = false;
      _resumeAutoAdvanceIfEligible();
    }
  }

  void _next() {
    final currentPage = _pageNotifier.value;
    if (currentPage >= _slides.length - 1) {
      _leave(widget.onGetStarted);
    } else {
      _goTo(currentPage + 1);
    }
  }

  void _leave(VoidCallback destination) {
    if (_leaving) return;
    _leaving = true;
    _pauseAutoAdvance();
    destination();
    // Re-arm in case the destination was pushed (not replaced) and we return.
    _leaveTimer?.cancel();
    _leaveTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        _leaving = false;
        _resumeAutoAdvanceIfEligible();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMidnight =
        isDark && theme.scaffoldBackgroundColor == Colors.black;
    final bg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : Colors.white);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _pageNotifier,
        builder: (context, currentPage, scaffoldChild) {
          return PopScope(
            // Slide 0 lets the system back gesture exit the app (or pop back
            // if opened as a tutorial preview); later slides step backward.
            canPop: currentPage == 0,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (currentPage > 0) {
                _goTo(currentPage - 1);
              }
            },
            child: scaffoldChild!,
          );
        },
        child: Scaffold(
          backgroundColor: bg,
          body: Stack(
            children: [
              const Positioned.fill(child: MeshGradientBackground()),
              SafeArea(
                bottom: false,
                child: ValueListenableBuilder<int>(
                  valueListenable: _pageNotifier,
                  builder: (context, currentPage, _) {
                    final slide = _slides[currentPage];
                    final isLast = currentPage == _slides.length - 1;

                    return Column(
                      children: [
                        _TopStoryHeader(
                          page: currentPage,
                          total: _slides.length,
                          autoProgress: _autoProgress,
                          isLast: isLast,
                          onSelectPage: _goTo,
                          onSkip: () => _leave(widget.onSkip),
                        ),
                        Expanded(
                          child: Listener(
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
                                } else if (notification
                                    is ScrollEndNotification) {
                                  _isDragging = false;
                                  _resumeAutoAdvanceIfEligible();
                                }
                                return false;
                              },
                              child: PageView.builder(
                                controller: _pages,
                                itemCount: _slides.length,
                                onPageChanged: _onPageChanged,
                                itemBuilder: (context, i) {
                                  final active = i == currentPage;
                                  return _SlidePage(
                                    index: i,
                                    slide: _slides[i],
                                    pageController: _pages,
                                    reduceMotion: _reduceMotion,
                                    entrance: _reduceMotion
                                        ? kAlwaysCompleteAnimation
                                        : (active
                                              ? _entrance
                                              : kAlwaysDismissedAnimation),
                                    // Inactive pages stay still → only one scene animates.
                                    ambient: active
                                        ? _ambient
                                        : kAlwaysDismissedAnimation,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        _BottomDock(
                          slide: slide,
                          isLast: isLast,
                          onPrimary: _next,
                          onLogin: widget.onLogin != null
                              ? () => _leave(widget.onLogin!)
                              : null,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── top story header ───────────────────────────────────────────────────────

class _TopStoryHeader extends StatelessWidget {
  const _TopStoryHeader({
    required this.page,
    required this.total,
    required this.autoProgress,
    required this.isLast,
    required this.onSelectPage,
    required this.onSkip,
  });

  final int page;
  final int total;
  final Animation<double> autoProgress;
  final bool isLast;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final trackColor = scheme.onSurface.withValues(alpha: isDark ? 0.14 : 0.10);
    final activeColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final activeGradient = isDark
        ? const [AppColors.indigo500, AppColors.indigo400]
        : const [AppColors.indigo600, AppColors.indigo500];

    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.spacious, 8, AppSpacing.spacious, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Segmented Story Auto-Progress Bar
          Row(
            children: List.generate(total, (i) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: i < total - 1 ? 6 : 0,
                  ),
                  child: Semantics(
                    button: true,
                    selected: i == page,
                    label: context.tr(
                      'onboarding.go_to_slide',
                      args: ['${i + 1}'],
                      fallback: 'Go to slide ${i + 1}',
                    ),
                    child: GestureDetector(
                      onTap: () => onSelectPage(i),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: SizedBox(
                            height: 4,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ColoredBox(color: trackColor),
                                if (i < page)
                                  ColoredBox(color: activeColor)
                                else if (i == page)
                                  RepaintBoundary(
                                    child: AnimatedBuilder(
                                      animation: autoProgress,
                                      builder: (context, _) {
                                        return FractionallySizedBox(
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          widthFactor: autoProgress.value.clamp(
                                            0.0,
                                            1.0,
                                          ),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: activeGradient,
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
                    ),
                  ),
                ),
              );
            }),
          ),
          // 2. Editorial Brand Counter (left) vs Borderless Text Skip (right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Semantics(
                  label: context.tr(
                    'onboarding.step_indicator',
                    args: ['${page + 1}', '$total'],
                    fallback: 'Step ${page + 1} of $total',
                  ),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.asset(
                          kVowlLogo,
                          width: 22,
                          height: 22,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: activeColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 13,
                              color: activeColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Vowl',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          letterSpacing: -0.2,
                          color: scheme.onSurface,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Container(
                          width: 3,
                          height: 3,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          context.tr(
                            'onboarding.step_counter',
                            args: ['${page + 1}', '$total'],
                            fallback: '${page + 1} of $total',
                          ),
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              AnimatedOpacity(
                opacity: isLast ? 0.0 : 1.0,
                duration: VowlMotion.fast,
                child: ExcludeSemantics(
                  excluding: isLast,
                  child: IgnorePointer(
                    ignoring: isLast,
                    child: Semantics(
                      button: true,
                      child: ScaleButton(
                        onTap: onSkip,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          padding: const EdgeInsetsDirectional.only(
                            start: 10,
                            end: 2,
                          ),
                          alignment: AlignmentDirectional.centerEnd,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.tr('onboarding.skip', fallback: 'Skip'),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── slide content ──────────────────────────────────────────────────────────

class _SlidePage extends StatefulWidget {
  const _SlidePage({
    required this.index,
    required this.slide,
    required this.pageController,
    required this.reduceMotion,
    required this.entrance,
    required this.ambient,
  });
  final int index;
  final _Slide slide;
  final PageController pageController;
  final bool reduceMotion;
  final Animation<double> entrance, ambient;

  @override
  State<_SlidePage> createState() => _SlidePageState();
}

class _SlidePageState extends State<_SlidePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, c) {
        // Compact, well-proportioned illustration stage with symmetrical
        // outer breathing room so (header -> image) == (cards -> CTA button)
        // and every slide aligns to the exact same vertical coordinates.
        final illH = (c.maxHeight * 0.37).clamp(142.0, 232.0);
        final imageToTitleGap = (c.maxHeight * 0.032).clamp(12.0, 20.0);
        final subtitleToCardsGap = (c.maxHeight * 0.034).clamp(12.0, 22.0);
        const expectedHeadlineH = 26.5;
        const expectedSubtitleH = 42.0;
        const expectedCardsH = 100.0;
        final expectedContentH =
            illH +
            imageToTitleGap +
            expectedHeadlineH +
            8.0 +
            expectedSubtitleH +
            subtitleToCardsGap +
            expectedCardsH;
        final outerGap = ((c.maxHeight - expectedContentH) / 2).clamp(
          10.0,
          72.0,
        );
        final headline = context.tr(
          widget.slide.headlineKey,
          fallback: widget.slide.headline,
        );
        final subtitle = context.tr(
          widget.slide.subtitleKey,
          fallback: widget.slide.subtitle,
        );
        final isCompactWidth = c.maxWidth < 350;

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: AppSpacing.spaciousPadding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: outerGap),
                AnimatedBuilder(
                  animation: widget.pageController,
                  builder: (context, child) {
                    double parallax = 0;
                    if (!widget.reduceMotion &&
                        widget.pageController.hasClients &&
                        widget.pageController.position.haveDimensions) {
                      parallax =
                          ((widget.pageController.page ??
                                      widget.index.toDouble()) -
                                  widget.index)
                              .clamp(-1.0, 1.0);
                    }
                    return Transform.translate(
                      offset: Offset(parallax * -22, 0),
                      child: child,
                    );
                  },
                  child: _IllustrationShowcase(
                    height: illH,
                    child: OnboardingIllustration(
                      index: widget.index,
                      entrance: widget.entrance,
                      ambient: widget.ambient,
                    ),
                  ),
                ),
                SizedBox(height: imageToTitleGap),
                // Title & subtitle lockup with consistent 1-line title + 2-line subtitle
                AnimatedBuilder(
                  animation: widget.entrance,
                  builder: (context, child) {
                    final t = widget.reduceMotion
                        ? 1.0
                        : Curves.easeOutCubic.transform(
                            widget.entrance.value.clamp(0.0, 1.0),
                          );
                    return Opacity(
                      opacity: (0.25 + 0.75 * t).clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, (1 - t) * 10),
                        child: child,
                      ),
                    );
                  },
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 318),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              headline,
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style:
                                  (theme.textTheme.headlineSmall ??
                                          const TextStyle())
                                      .copyWith(
                                        fontFamily: 'Outfit',
                                        fontSize: isCompactWidth ? 20.5 : 23.0,
                                        fontWeight: FontWeight.w800,
                                        height: 1.15,
                                        letterSpacing: -0.5,
                                        color: scheme.onSurface,
                                      ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 42),
                            child: Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontFamily: 'Outfit',
                                fontSize: isCompactWidth ? 13.5 : 14.5,
                                fontWeight: FontWeight.w400,
                                height: 1.44,
                                color: scheme.onSurface.withValues(alpha: 0.68),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: subtitleToCardsGap),
                // 3 uniform equal-width, equal-height feature cards
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 368),
                    child: _FeatureHighlightsRow(
                      features: widget.slide.features,
                      entrance: widget.entrance,
                      reduceMotion: widget.reduceMotion,
                    ),
                  ),
                ),
                SizedBox(height: outerGap),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Framed compact hero stage with soft halo glow and tactile tap bounce.
class _IllustrationShowcase extends StatefulWidget {
  const _IllustrationShowcase({required this.height, required this.child});
  final double height;
  final Widget child;

  @override
  State<_IllustrationShowcase> createState() => _IllustrationShowcaseState();
}

class _IllustrationShowcaseState extends State<_IllustrationShowcase>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 1.0,
    end: 0.96,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTap() {
    HapticFeedback.lightImpact();
    _controller.forward().then((_) {
      if (mounted) _controller.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final haloSize = widget.height * 0.96;

    return GestureDetector(
      onTap: _onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: widget.height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Soft ambient halo ring behind the compact SVG stage
            IgnorePointer(
              child: Container(
                width: haloSize,
                height: haloSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.indigo500.withValues(
                        alpha: isDark ? 0.14 : 0.08,
                      ),
                      AppColors.indigo500.withValues(
                        alpha: isDark ? 0.04 : 0.02,
                      ),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.65, 1.0],
                  ),
                  border: Border.all(
                    color: AppColors.indigo500.withValues(
                      alpha: isDark ? 0.14 : 0.08,
                    ),
                    width: 1,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: AnimatedBuilder(
                animation: _scale,
                builder: (context, child) =>
                    Transform.scale(scale: _scale.value, child: child),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Row of 3 equal-width, equal-height informational feature cards.
class _FeatureHighlightsRow extends StatelessWidget {
  const _FeatureHighlightsRow({
    required this.features,
    required this.entrance,
    required this.reduceMotion,
  });

  final List<_Feature> features;
  final Animation<double> entrance;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < features.length; i++) ...[
            Expanded(
              child: _FeatureHighlightCard(
                feature: features[i],
                index: i,
                entrance: entrance,
                reduceMotion: reduceMotion,
              ),
            ),
            if (i < features.length - 1) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }
}

class _FeatureHighlightCard extends StatelessWidget {
  const _FeatureHighlightCard({
    required this.feature,
    required this.index,
    required this.entrance,
    required this.reduceMotion,
  });

  final _Feature feature;
  final int index;
  final Animation<double> entrance;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isMidnight = isDark && theme.scaffoldBackgroundColor == Colors.black;

    final cardFill = isMidnight
        ? AppColors.midnightNavy
        : (isDark
              ? AppColors.slate800.withValues(alpha: 0.72)
              : Colors.white.withValues(alpha: 0.92));
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: isMidnight ? 0.12 : 0.08)
        : AppColors.slate200.withValues(alpha: 0.90);

    final iconColor = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final badgeBg = isDark
        ? AppColors.indigo500.withValues(alpha: 0.16)
        : AppColors.indigo50;
    final badgeBorder = AppColors.indigo500.withValues(
      alpha: isDark ? 0.26 : 0.12,
    );

    final label = context.tr(feature.titleKey, fallback: feature.title);

    final card = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 96),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: cardFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cardBorder, width: 1),
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: AppColors.slate900.withValues(alpha: 0.035),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: badgeBorder, width: 1),
              ),
              child: Icon(feature.icon, size: 18, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.22,
                letterSpacing: -0.1,
                color: scheme.onSurface.withValues(alpha: 0.88),
              ),
            ),
          ],
        ),
      ),
    );

    if (reduceMotion) return card;

    final start = (0.12 + index * 0.12).clamp(0.0, 0.7);
    final end = (start + 0.45).clamp(0.0, 1.0);

    return AnimatedBuilder(
      animation: entrance,
      builder: (context, child) {
        final raw = ((entrance.value - start) / (end - start)).clamp(0.0, 1.0);
        final t = Curves.easeOutCubic.transform(raw);
        return Opacity(
          opacity: (0.2 + 0.8 * t).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 8),
            child: child,
          ),
        );
      },
      child: card,
    );
  }
}

// ── bottom brand dock ──────────────────────────────────────────────────────

class _BottomDock extends StatelessWidget {
  const _BottomDock({
    required this.slide,
    required this.isLast,
    required this.onPrimary,
    this.onLogin,
  });

  final _Slide slide;
  final bool isLast;
  final VoidCallback onPrimary;
  final VoidCallback? onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final systemBottom = math.max(
      MediaQuery.paddingOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );
    final double dockBottomPadding = systemBottom >= 36
        ? systemBottom + 12.0
        : (systemBottom > 0 ? systemBottom + 14.0 : 24.0);
    final linkColor = isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.spacious,
        13,
        AppSpacing.spacious,
        dockBottomPadding,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: Semantics(
                button: true,
                child: ScaleButton(
                  onTap: onPrimary,
                  scaleDown: 0.97,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 54),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: slide.buttonGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.indigo500.withValues(alpha: 0.34),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: VowlMotion.fast,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: child,
                          ),
                          child: Padding(
                            key: ValueKey<bool>(isLast),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Text(
                              isLast
                                  ? context.tr(
                                      'onboarding.get_started',
                                      fallback: 'Get Started',
                                    )
                                  : context.tr(
                                      'onboarding.continue',
                                      fallback: 'Continue',
                                    ),
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                color: Colors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (onLogin != null) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: onLogin,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        context.tr(
                          'onboarding.have_account',
                          fallback: 'Already have an account? ',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        context.tr('onboarding.log_in', fallback: 'Log In'),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: linkColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
