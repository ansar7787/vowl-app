import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/onboarding/onboarding_illustrations.dart';
import 'package:vowl/features/onboarding/onboarding_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('Outfit')
      ..addFont(rootBundle.load('assets/fonts/Outfit-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Outfit-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Outfit-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Outfit-ExtraBold.ttf'));
    await loader.load();
  });

  Widget buildScreenHarness({
    required Size physicalSize,
    double textScale = 1.0,
    bool disableAnimations = false,
    VoidCallback? onSkip,
    VoidCallback? onGetStarted,
    VoidCallback? onLogin,
  }) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, child) => MediaQuery(
        data: MediaQueryData(
          size: physicalSize,
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          home: OnboardingScreen(
            onSkip: onSkip ?? () {},
            onGetStarted: onGetStarted ?? () {},
            onLogin: onLogin ?? () {},
          ),
        ),
      ),
    );
  }

  group('OnboardingScreen Visual, Responsive & Accessibility Verification', () {
    setUp(() {
      VowlMotion.lowAnimationModeOverride.value = true;
    });

    tearDown(() {
      VowlMotion.lowAnimationModeOverride.value = false;
    });

    testWidgets(
      'small phone (360x640) text scale 1.0 renders all 4 slides with no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360 * 2, 640 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(360, 640),
            textScale: 1.0,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        // Slide 1
        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Advance to Slide 2
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Translate & Learn'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Advance to Slide 3
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Build a Daily Habit'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Advance to Slide 4
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Play 1v1 Duels'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'compact phone (320x568) text scale 1.0 (iPhone SE) renders all 4 slides with no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(320, 568),
            textScale: 1.0,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        // Slide 1
        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Advance to Slide 2
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Translate & Learn'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Advance to Slide 3
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Build a Daily Habit'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Advance to Slide 4
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Play 1v1 Duels'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'standard iPhone (390x844) renders all 4 slides with no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 3, 844 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(390, 844),
            textScale: 1.0,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Translate & Learn'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Build a Daily Habit'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Play 1v1 Duels'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'large phone (412x915) text scale 1.5 renders all 4 slides with no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(412 * 3, 915 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(412, 915),
            textScale: 1.5,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Translate & Learn'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Build a Daily Habit'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Play 1v1 Duels'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'tall flagship (430x932) text scale 1.25 renders all 4 slides with no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(430 * 3, 932 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(430, 932),
            textScale: 1.25,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Translate & Learn'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Build a Daily Habit'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Play 1v1 Duels'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'tablet / foldable (600x960) text scale 1.0 renders all 4 slides with no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(600 * 2, 960 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(600, 960),
            textScale: 1.0,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Translate & Learn'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Build a Daily Habit'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Play 1v1 Duels'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('illustrations expose correct accessibility semantic labels', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildScreenHarness(
          physicalSize: const Size(390, 844),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      expect(
        find.bySemanticsLabel(OnboardingIllustration.labels[0]),
        findsOneWidget,
      );
    });

    testWidgets(
      'interactive controls meet minimum 48dp touch target requirements',
      (tester) async {
        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(390, 844),
            disableAnimations: true,
          ),
        );
        await tester.pump();

        // Skip button
        final skipButtonFinder = find.widgetWithText(ScaleButton, 'Skip');
        final skipSize = tester.getSize(skipButtonFinder);
        expect(skipSize.height, greaterThanOrEqualTo(48.0));
        expect(skipSize.width, greaterThanOrEqualTo(48.0));

        // Primary Continue button (height: 52dp)
        final primaryButtonFinder = find.widgetWithText(
          ScaleButton,
          'Continue',
        );
        final continueSize = tester.getSize(primaryButtonFinder);
        expect(continueSize.height, greaterThanOrEqualTo(48.0));
      },
    );

    testWidgets('callbacks fire on user interaction', (tester) async {
      bool skipFired = false;
      bool getStartedFired = false;

      await tester.pumpWidget(
        buildScreenHarness(
          physicalSize: const Size(390, 844),
          disableAnimations: true,
          onSkip: () => skipFired = true,
          onGetStarted: () => getStartedFired = true,
        ),
      );
      await tester.pump();

      // Tap skip
      await tester.tap(find.text('Skip'));
      await tester.pump(const Duration(milliseconds: 750));
      expect(skipFired, isTrue);

      // Navigate to slide 4 and tap Get Started
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Get Started'), findsOneWidget);
      await tester.tap(find.text('Get Started'));
      await tester.pump(const Duration(milliseconds: 750));
      expect(getStartedFired, isTrue);
    });

    testWidgets('renders punchy 1-line features across slides', (tester) async {
      await tester.pumpWidget(
        buildScreenHarness(
          physicalSize: const Size(390, 844),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      // Slide 1 features
      expect(find.text('Voice\nPractice'), findsOneWidget);
      expect(find.text('Word\nPuzzles'), findsOneWidget);
      expect(find.text('US & UK\nVoices'), findsOneWidget);

      // Slide 2 features
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Offline\nTranslate'), findsOneWidget);
      expect(find.text('Daily 10\nWords'), findsOneWidget);
      expect(find.text('Works\nOffline'), findsOneWidget);

      // Slide 3 features
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Streak\nShields'), findsOneWidget);
      expect(find.text('Outfits\n& Badges'), findsOneWidget);
      expect(find.text('Word\nReview'), findsOneWidget);

      // Slide 4 features
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Live 1v1\nMatches'), findsOneWidget);
      expect(find.text('Timed\nRounds'), findsOneWidget);
      expect(find.text('Ranks\n& Coins'), findsOneWidget);
    });

    testWidgets(
      'feature highlights render inside uniform equal-size cards without toggle checkmarks',
      (tester) async {
        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(390, 844),
            disableAnimations: false,
          ),
        );
        await tester.pump();

        expect(find.text('Voice\nPractice'), findsOneWidget);
        expect(find.text('Word\nPuzzles'), findsOneWidget);
        expect(find.text('US & UK\nVoices'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle_rounded), findsNothing);

        // Verify all 3 cards have identical width & height.
        final cardFinder = find.descendant(
          of: find.byType(IntrinsicHeight),
          matching: find.byType(Container),
        );
        final cardSizes = cardFinder
            .evaluate()
            .map((e) => tester.getSize(find.byElementPredicate((el) => el == e)))
            .where((s) => s.height >= 96 && s.width > 70)
            .toList();
        expect(cardSizes.length, 3);
        expect(cardSizes[0].width, closeTo(cardSizes[1].width, 0.5));
        expect(cardSizes[1].width, closeTo(cardSizes[2].width, 0.5));
        expect(cardSizes[0].height, closeTo(cardSizes[1].height, 0.5));
        expect(cardSizes[1].height, closeTo(cardSizes[2].height, 0.5));

        // Tapping an informational highlight does not turn it into a checked button.
        await tester.tap(find.text('Voice\nPractice'));
        await tester.pump();
        expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('tapping illustration stage triggers tactile scale reaction', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildScreenHarness(
          physicalSize: const Size(390, 844),
          disableAnimations: false,
        ),
      );
      await tester.pump();

      final illFinder = find.byType(OnboardingIllustration).first;
      expect(illFinder, findsOneWidget);

      // Tap stage
      await tester.tap(illFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping top progress segment navigates directly to target slide', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildScreenHarness(
          physicalSize: const Size(390, 844),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      // On Slide 1
      expect(find.text('Speak & Play English'), findsOneWidget);

      // Tap segment 3 (index 2)
      final segment3Finder = find.bySemanticsLabel('Go to slide 3');
      expect(segment3Finder, findsOneWidget);
      await tester.tap(segment3Finder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Build a Daily Habit'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('auto-swipes across slides and stays gracefully on final slide', (
      tester,
    ) async {
      VowlMotion.lowAnimationModeOverride.value = false;
      await tester.pumpWidget(
        buildScreenHarness(
          physicalSize: const Size(390, 844),
          disableAnimations: false,
        ),
      );
      await tester.pump();

      expect(find.text('1 of 4'), findsOneWidget);

      // Advance through Slide 1 -> 2 -> 3 -> 4 automatically.
      for (final expectedCounter in ['2 of 4', '3 of 4', '4 of 4']) {
        await tester.pump(const Duration(milliseconds: 5000));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pump();
        expect(find.text(expectedCounter), findsOneWidget);
      }

      // Waiting another full cycle on Slide 4 stays on Slide 4 cleanly.
      await tester.pump(const Duration(milliseconds: 5000));
      expect(find.text('4 of 4'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'illustration top spacing and image-to-title gap are identical across all 4 slides',
      (tester) async {
        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(390, 844),
            disableAnimations: true,
          ),
        );
        await tester.pump();

        expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
        expect(find.byIcon(Icons.rocket_launch_rounded), findsNothing);

        final slide1Top = tester
            .getTopLeft(find.byType(OnboardingIllustration))
            .dy;
        final slide1ImgBottom = tester
            .getBottomLeft(find.byType(OnboardingIllustration))
            .dy;
        final slide1TitleTop = tester
            .getTopLeft(find.text('Speak & Play English'))
            .dy;
        final slide1Gap = slide1TitleTop - slide1ImgBottom;

        final slideTitles = [
          'Translate & Learn',
          'Build a Daily Habit',
          'Play 1v1 Duels',
        ];

        for (int idx = 0; idx < slideTitles.length; idx++) {
          await tester.tap(find.text('Continue'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          final activeIllustration = find.byType(OnboardingIllustration).last;
          final currentTop = tester.getTopLeft(activeIllustration).dy;
          final currentImgBottom = tester.getBottomLeft(activeIllustration).dy;
          final currentTitleTop = tester.getTopLeft(find.text(slideTitles[idx])).dy;
          final currentGap = currentTitleTop - currentImgBottom;

          expect(
            currentTop,
            closeTo(slide1Top, 0.01),
            reason: 'Slide ${idx + 2} illustration top offset must match Slide 1',
          );
          expect(
            currentGap,
            closeTo(slide1Gap, 0.01),
            reason: 'Slide ${idx + 2} image-to-title gap must match Slide 1',
          );
        }

        expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
        expect(find.byIcon(Icons.rocket_launch_rounded), findsNothing);
        expect(find.byIcon(Icons.person_rounded), findsNothing);
        // Only OnboardingIllustration wraps its SVG stage in FittedBox; zero text uses FittedBox.
        expect(
          find.descendant(
            of: find.byType(Text),
            matching: find.byType(FittedBox),
          ),
          findsNothing,
        );
        expect(
          find.ancestor(
            of: find.text('Continue'),
            matching: find.byType(FittedBox),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'top (Vowl header to image) and bottom (cards to CTA) spacing are balanced and overflow-free at 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(360 * 2, 780 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(360, 780),
            textScale: 1.0,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        final pageViewTop = tester.getTopLeft(find.byType(PageView)).dy;
        final imgTop =
            tester.getTopLeft(find.byType(OnboardingIllustration)).dy - 6.0;
        final topOuterSpace = imgTop - pageViewTop;

        final pageViewBottom = tester.getBottomLeft(find.byType(PageView)).dy;
        final cardsBottom = tester.getBottomLeft(find.byType(IntrinsicHeight)).dy;
        final bottomOuterSpace = pageViewBottom - cardsBottom;

        // Top outer gap inside PageView and bottom outer gap match symmetrically.
        expect((topOuterSpace - bottomOuterSpace).abs(), lessThanOrEqualTo(4.0));

        // Verify extreme 2.0x accessibility text scale still produces zero overflow.
        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(360, 780),
            textScale: 2.0,
            disableAnimations: true,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'dark and midnight modes render cleanly and titles/subtitles/cards keep 1/2/2 line rhythm in Outfit',
      (tester) async {
        // Test Dark & Midnight themes
        for (final scaffoldBg in [const Color(0xFF0F172A), Colors.black]) {
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (context, child) => MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 640),
                  disableAnimations: true,
                ),
                child: MaterialApp(
                  theme: ThemeData.dark().copyWith(
                    scaffoldBackgroundColor: scaffoldBg,
                  ),
                  home: OnboardingScreen(
                    onSkip: () {},
                    onGetStarted: () {},
                    onLogin: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }

        // Verify exact 1-line title, 2-line subtitle, and 2-line card text metrics in Outfit on 360x640.
        tester.view.physicalSize = const Size(360 * 2, 640 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildScreenHarness(
            physicalSize: const Size(360, 640),
            textScale: 1.0,
            disableAnimations: true,
          ),
        );
        await tester.pump();

        final slideData = [
          (
            'Speak & Play English',
            'Practice speaking, listening, and word puzzles across 100 guided games.',
            ['Voice\nPractice', 'Word\nPuzzles', 'US & UK\nVoices'],
          ),
          (
            'Translate & Learn',
            'Translate 50+ languages offline and practice 10 new words every day.',
            ['Offline\nTranslate', 'Daily 10\nWords', 'Works\nOffline'],
          ),
          (
            'Build a Daily Habit',
            'Save your streak with shields, dress up your buddy, and review past words.',
            ['Streak\nShields', 'Outfits\n& Badges', 'Word\nReview'],
          ),
          (
            'Play 1v1 Duels',
            'Face real players in timed 1v1 word rounds to climb ranks and win coins.',
            ['Live 1v1\nMatches', 'Timed\nRounds', 'Ranks\n& Coins'],
          ),
        ];

        for (int i = 0; i < slideData.length; i++) {
          final (title, subtitle, cards) = slideData[i];
          if (i > 0) {
            await tester.tap(find.text('Continue'));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
          }

          final titleBox = tester.renderObject(find.text(title)) as dynamic;
          final titleLines =
              (titleBox.text as InlineSpan)
                  .toPlainText(); // verify widget exists
          expect(titleLines, title);
          final titlePainter = TextPainter(
            text: TextSpan(
              text: title,
              style: tester.widget<Text>(find.text(title)).style,
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: 318);
          expect(
            titlePainter.computeLineMetrics().length,
            1,
            reason: 'Slide ${i + 1} title "$title" must be 1 line',
          );

          final subPainter = TextPainter(
            text: TextSpan(
              text: subtitle,
              style: tester.widget<Text>(find.text(subtitle)).style,
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: 312);
          expect(
            subPainter.computeLineMetrics().length,
            2,
            reason: 'Slide ${i + 1} subtitle must be 2 lines',
          );

          for (final cardLabel in cards) {
            final cardPainter = TextPainter(
              text: TextSpan(
                text: cardLabel,
                style: tester.widget<Text>(find.text(cardLabel)).style,
              ),
              textDirection: TextDirection.ltr,
            )..layout(maxWidth: 80);
            expect(
              cardPainter.computeLineMetrics().length,
              2,
              reason: 'Card "$cardLabel" must be 2 lines',
            );
          }
        }
      },
    );

    testWidgets(
      'system back on slide 1 allows app exit without firing onSkip, and steps back on later slides',
      (tester) async {
        bool skipFired = false;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (context, child) => MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 780),
                disableAnimations: true,
              ),
              child: MaterialApp(
                home: OnboardingScreen(
                  onSkip: () => skipFired = true,
                  onGetStarted: () {},
                  onLogin: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // On Slide 1 (index 0), PopScope allows system back to close/pop.
        final popScopeFinder = find.descendant(
          of: find.byType(OnboardingScreen),
          matching: find.byWidgetPredicate((w) => w is PopScope),
        );
        expect((tester.widget(popScopeFinder) as PopScope).canPop, isTrue);

        // System back on Slide 1 does not skip forward to WelcomeSetup.
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(skipFired, isFalse);

        // Advance to Slide 2 (index 1): PopScope intercepts back to step back.
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Translate & Learn'), findsOneWidget);
        expect((tester.widget(popScopeFinder) as PopScope).canPop, isFalse);

        // Mobile back on Slide 2 returns to Slide 1 (still without firing skip).
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(skipFired, isFalse);
        expect((tester.widget(popScopeFinder) as PopScope).canPop, isTrue);
      },
    );

    testWidgets(
      'bottom dock clears 3-button Android nav bar (48dp) and gesture bar (24dp) without conflict',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetPadding();
          tester.view.resetViewPadding();
        });

        for (final bottomInset in [48.0, 24.0]) {
          tester.view.padding = FakeViewPadding(
            top: 24 * 2,
            bottom: bottomInset * 2,
          );
          tester.view.viewPadding = FakeViewPadding(
            top: 24 * 2,
            bottom: bottomInset * 2,
          );

          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (context, child) => MaterialApp(
                home: OnboardingScreen(
                  onSkip: () {},
                  onGetStarted: () {},
                  onLogin: () {},
                ),
              ),
            ),
          );
          await tester.pump();

          final loginBottom = tester.getBottomLeft(find.text('Log In')).dy;
          expect(
            loginBottom,
            lessThanOrEqualTo(844.0 - bottomInset - 12.0),
            reason: 'Bottom dock must stay safely above $bottomInset dp nav bar',
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
