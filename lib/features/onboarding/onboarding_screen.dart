import 'dart:async';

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

/// Four-slide onboarding.
///
/// Designed to fit 100% of the screen height on standard viewports, with a
/// sliver/scrollable fallback for smaller screens or larger accessibility text.
/// Uses [ValueNotifier] for reactive updates instead of [setState] for maximum frame rate.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onSkip,
    required this.onGetStarted,
    this.onLogin,
  });

  /// "Skip" – go to wherever your current onboarding Skip goes.
  final VoidCallback onSkip;

  /// "Get Started" on the final slide.
  final VoidCallback onGetStarted;

  /// Optional callback for login route (kept for API compatibility).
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

  /// Signature Vowl primary Indigo brand gradient for all slides.
  List<Color> get buttonGradient => const [
    AppColors.indigo600,
    AppColors.indigo500,
  ];

  /// Brand accent for interactive elements and highlights.
  Color get ink => AppColors.indigo600;
}

const _slides = <_Slide>[
  _Slide(
    headlineKey: 'onboarding.slide1_headline',
    headline: 'Speak English With Confidence',
    subtitleKey: 'onboarding.slide1_subtitle',
    subtitle:
        'Play interactive games that train your pronunciation and real-time conversation.',
    features: [
      _Feature(Icons.mic_rounded, 'onboarding.slide1_f1', 'Voice Practice'),
      _Feature(Icons.extension_rounded, 'onboarding.slide1_f2', 'Word Puzzles'),
      _Feature(Icons.public_rounded, 'onboarding.slide1_f3', 'US & UK Voices'),
    ],
  ),
  _Slide(
    headlineKey: 'onboarding.slide2_headline',
    headline: 'Translate & Learn 50+ Languages',
    subtitleKey: 'onboarding.slide2_subtitle',
    subtitle:
        'Instant offline translations and daily word accelerators to expand your vocabulary anywhere.',
    features: [
      _Feature(
        Icons.translate_rounded,
        'onboarding.slide2_f1',
        'Offline Translator',
      ),
      _Feature(
        Icons.auto_stories_rounded,
        'onboarding.slide2_f2',
        'Daily 10 Words',
      ),
      _Feature(Icons.public_off_rounded, 'onboarding.slide2_f3', 'Offline Mode'),
    ],
  ),
  _Slide(
    headlineKey: 'onboarding.slide3_headline',
    headline: 'Build an Unbreakable Habit',
    subtitleKey: 'onboarding.slide3_subtitle',
    subtitle:
        'Earn daily streaks, unlock outfits for your buddy, and celebrate real progress.',
    features: [
      _Feature(Icons.shield_rounded, 'onboarding.slide3_f1', 'Streak Shields'),
      _Feature(
        Icons.checkroom_rounded,
        'onboarding.slide3_f2',
        'Outfits & Badges',
      ),
      _Feature(
        Icons.autorenew_rounded,
        'onboarding.slide3_f3',
        'Spaced Memory',
      ),
    ],
  ),
  _Slide(
    headlineKey: 'onboarding.slide4_headline',
    headline: 'Clash in Real-Time 1v1 Duels',
    subtitleKey: 'onboarding.slide4_subtitle',
    subtitle:
        'Challenge live players worldwide or sharpen your skills against smart AI in lightning word battles.',
    features: [
      _Feature(
        Icons.sports_esports_rounded,
        'onboarding.slide4_f1',
        'Real-Time Arena',
      ),
      _Feature(
        Icons.timer_rounded,
        'onboarding.slide4_f2',
        'Lightning Rounds',
      ),
      _Feature(
        Icons.emoji_events_rounded,
        'onboarding.slide4_f3',
        'Trophies & Coins',
      ),
    ],
  ),
];

// ── screen state ───────────────────────────────────────────────────────────

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _pages = PageController();

  /// Exactly two controllers for the whole screen, however many slides:
  /// one-shot entrance for the active slide + one shared ambient loop.
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  late final _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  /// Value notifier driving reactive updates (zero setState calls).
  final ValueNotifier<int> _pageNotifier = ValueNotifier<int>(0);

  bool _animating = false; // guards rapid Continue taps
  bool _leaving = false; // guards double navigation
  bool _reduceMotion = false;
  bool _foreground = true;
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
    if (index == 3 && mounted) {
      try {
        precacheImage(const AssetImage(kVowlyHead), context);
      } catch (_) {}
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

  void _syncMotion() {
    if (_reduceMotion) {
      _ambient.stop();
      _entrance.value = 1;
      return;
    }
    if (_foreground && !_ambient.isAnimating) _ambient.repeat();
    if (!_entrance.isAnimating && _entrance.value == 0) _entrance.forward();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _syncMotion();
    } else {
      _ambient.stop(); // no ticking while backgrounded
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _leaveTimer?.cancel();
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
    _preWarmSlide(i + 1);
  }

  Future<void> _goTo(int page) async {
    if (_animating || page < 0 || page >= _slides.length) return;
    _animating = true;
    try {
      await _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeInOutCubic,
      );
    } finally {
      _animating = false;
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
    destination();
    // Re-arm in case the destination was pushed (not replaced) and we return.
    _leaveTimer?.cancel();
    _leaveTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) _leaving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final bg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : Colors.white);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: bg,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          final currentPage = _pageNotifier.value;
          if (currentPage > 0) {
            _goTo(currentPage - 1); // back steps through slides first
          } else {
            _leave(widget.onSkip);
          }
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
                        _Header(
                          page: currentPage,
                          total: _slides.length,
                          ink: slide.ink,
                          onSkip: () => _leave(widget.onSkip),
                        ),
                        Expanded(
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
                        _BottomBar(
                          page: currentPage,
                          total: _slides.length,
                          slide: slide,
                          isLast: isLast,
                          onPrimary: _next,
                          onPageSelect: _goTo,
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

// ── pieces ─────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({
    required this.page,
    required this.total,
    required this.ink,
    required this.onSkip,
  });
  final int page, total;
  final Color ink;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveInk = isDark ? AppColors.indigo400 : ink;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(AppSpacing.spacious, 6, 12, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Semantics(
            label: context.tr(
              'onboarding.step_indicator',
              args: ['${page + 1}', '$total'],
              fallback: 'Step ${page + 1} of $total',
            ),
            excludeSemantics: true,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: effectiveInk.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: effectiveInk.withValues(alpha: .25),
                  width: 1,
                ),
              ),
              child: Text(
                context.tr(
                  'onboarding.step_counter',
                  args: ['${page + 1}', '$total'],
                  fallback: '${page + 1} of $total',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: effectiveInk,
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            child: ScaleButton(
              onTap: onSkip,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  context.tr('onboarding.skip', fallback: 'Skip'),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, c) {
        // Dynamic illustration height: scales with viewport height (hero 52% proportion)
        final illH = (c.maxHeight * 0.52).clamp(180.0, 340.0);
        final headline = context.tr(
          widget.slide.headlineKey,
          fallback: widget.slide.headline,
        );
        final subtitle = context.tr(
          widget.slide.subtitleKey,
          fallback: widget.slide.subtitle,
        );

        return Stack(
          children: [
            // Soft gradient blob behind illustration
            Positioned(
              top: c.maxHeight * 0.05,
              left: 0,
              right: 0,
              height: illH + 80,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.indigo500.withValues(
                            alpha: isDark ? 0.08 : 0.06,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: AppSpacing.spaciousPadding,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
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
                          offset: Offset(parallax * -30, 0),
                          child: child,
                        );
                      },
                      child: _TactileStage(
                        height: illH,
                        child: OnboardingIllustration(
                          index: widget.index,
                          entrance: widget.entrance,
                          ambient: widget.ambient,
                        ),
                      ),
                    ),
                    SizedBox(height: (c.maxHeight * 0.045).clamp(12.0, 28.0)),
                    // Narrower funnel text lockup (maxWidth 320) for visual rhythm
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              header: true,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  headline,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  style:
                                      (theme.textTheme.headlineSmall ??
                                              const TextStyle())
                                          .copyWith(
                                            fontFamily: 'Outfit',
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                            height: 1.15,
                                            letterSpacing: -0.5,
                                            color: scheme.onSurface,
                                          ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontFamily: 'Outfit',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w400,
                                height: 1.45,
                                color: scheme.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Single horizontal row of 3 scannable feature pills
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (
                            int i = 0;
                            i < widget.slide.features.length;
                            i++
                          ) ...[
                            Flexible(
                              child: _FeaturePill(
                                feature: widget.slide.features[i],
                                ink: widget.slide.ink,
                              ),
                            ),
                            if (i < widget.slide.features.length - 1)
                              const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TactileStage extends StatefulWidget {
  const _TactileStage({required this.height, required this.child});
  final double height;
  final Widget child;

  @override
  State<_TactileStage> createState() => _TactileStageState();
}

class _TactileStageState extends State<_TactileStage>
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
    return GestureDetector(
      onTap: _onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: widget.height,
        child: Column(
          children: [
            Expanded(
              child: AnimatedBuilder(
                animation: _scale,
                builder: (context, child) =>
                    Transform.scale(scale: _scale.value, child: child),
                child: widget.child,
              ),
            ),
            // Soft ground shadow creating floating depth
            IgnorePointer(
              child: Container(
                height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 60),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : Colors.black.withValues(alpha: 0.06),
                      blurRadius: 24,
                      spreadRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturePill extends StatefulWidget {
  const _FeaturePill({required this.feature, required this.ink});
  final _Feature feature;
  final Color ink;

  @override
  State<_FeaturePill> createState() => _FeaturePillState();
}

class _FeaturePillState extends State<_FeaturePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 1.0,
    end: 0.93,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  bool _selected = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTap() {
    HapticFeedback.selectionClick();
    setState(() {
      _selected = !_selected;
    });
    _controller.forward().then((_) {
      if (mounted) _controller.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveInk = isDark ? AppColors.indigo400 : widget.ink;
    final scheme = theme.colorScheme;

    final unselectedBg = effectiveInk.withValues(alpha: isDark ? .16 : .08);
    final unselectedBorder = effectiveInk.withValues(alpha: isDark ? .30 : .18);
    final pillLabel = context.tr(
      widget.feature.titleKey,
      fallback: widget.feature.title,
    );

    return Semantics(
      button: true,
      selected: _selected,
      label: context.tr(
        _selected
            ? 'onboarding.feature_selected'
            : 'onboarding.feature_unselected',
        args: [pillLabel],
        fallback: '$pillLabel, ${_selected ? "selected" : "unselected"}',
      ),
      child: GestureDetector(
        onTap: _onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _scale,
          builder: (context, child) =>
              Transform.scale(scale: _scale.value, child: child),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _selected
                    ? const [AppColors.indigo600, AppColors.indigo500]
                    : [unselectedBg, unselectedBg],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _selected ? Colors.transparent : unselectedBorder,
                width: 1.2,
              ),
              boxShadow: _selected
                  ? [
                      BoxShadow(
                        color: AppColors.indigo600.withValues(alpha: 0.32),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    _selected
                        ? Icons.check_circle_rounded
                        : widget.feature.icon,
                    key: ValueKey<bool>(_selected),
                    size: 14,
                    color: _selected ? Colors.white : effectiveInk,
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5,
                        fontWeight: _selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        letterSpacing: -0.1,
                        color: _selected ? Colors.white : scheme.onSurface,
                      ),
                      child: Text(pillLabel, maxLines: 1, softWrap: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.page,
    required this.total,
    required this.slide,
    required this.isLast,
    required this.onPrimary,
    this.onPageSelect,
  });
  final int page, total;
  final _Slide slide;
  final bool isLast;
  final VoidCallback onPrimary;
  final ValueChanged<int>? onPageSelect;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveInk = isDark ? AppColors.indigo400 : slide.ink;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.spacious,
        12,
        AppSpacing.spacious,
        bottomPadding > 0 ? bottomPadding + 12 : 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Smooth expanding pill page indicator with interactive tap navigation
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(total, (i) {
                final isSelected = i == page;
                return GestureDetector(
                  onTap: onPageSelect != null ? () => onPageSelect!(i) : null,
                  behavior: HitTestBehavior.opaque,
                  child: Semantics(
                    button: true,
                    label: context.tr(
                      'onboarding.go_to_slide',
                      args: ['${i + 1}'],
                      fallback: 'Go to slide ${i + 1}',
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeInOutCubic,
                        width: isSelected ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? effectiveInk
                              : effectiveInk.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: Semantics(
                button: true,
                child: ScaleButton(
                  onTap: onPrimary,
                  scaleDown: 0.97,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: slide.buttonGradient,
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: slide.buttonGradient.last.withValues(
                            alpha: 0.32,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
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
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
