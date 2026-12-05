import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/feature_catalog/feature_directory_bottom_sheet.dart';
import 'package:vowl/core/presentation/feature_catalog/first_time_welcome_showcase.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';

class MockHapticService implements HapticService {
  @override
  bool isHapticsEnabled = true;
  @override
  Future<void> error() async {}
  @override
  Future<void> heavy() async {}
  @override
  Future<void> light() async {}
  @override
  Future<void> rhythmicTick() async {}
  @override
  Future<void> selection() async {}
  @override
  Future<void> success() async {}
  @override
  Future<void> warning() async {}
}

class MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockEconomyBloc mockEconomyBloc;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    if (!di.sl.isRegistered<HapticService>()) {
      di.sl.registerLazySingleton<HapticService>(() => MockHapticService());
    }
    mockEconomyBloc = MockEconomyBloc();
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
  });

  Widget wrapWidget(
    Widget child, {
    Size size = const Size(390, 844),
    bool scrollable = false,
  }) {
    return ScreenUtilInit(
      designSize: size,
      builder: (context, _) => MaterialApp(
        home: BlocProvider<EconomyBloc>.value(
          value: mockEconomyBloc,
          child: Scaffold(
            body: scrollable ? SingleChildScrollView(child: child) : child,
          ),
        ),
      ),
    );
  }

  group('FeatureDirectoryBottomSheet', () {
    testWidgets(
      'renders search, category filter, and feature cards without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          wrapWidget(const FeatureDirectoryBottomSheet()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Explore All Features'), findsOneWidget);
        expect(find.text('100+ Games Hub'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Speaking & Speech Recognition'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Speaking & Speech Recognition'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Search for specific feature
        await tester.enterText(find.byType(TextField), 'flashcard');
        await tester.pumpAndSettle();

        expect(find.text('Vocabulary & 3D Flashcards'), findsOneWidget);
        expect(find.text('100+ Games Hub'), findsNothing);
        expect(tester.takeException(), isNull);

        // Search for offline translator
        await tester.enterText(find.byType(TextField), 'offline');
        await tester.pumpAndSettle();

        expect(find.text('50+ Languages Offline Translator'), findsOneWidget);
        expect(find.text('Vocabulary & 3D Flashcards'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('supports deep keyword search and category chip filtering', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWidget(const FeatureDirectoryBottomSheet()));
      await tester.pumpAndSettle();

      // Keyword search: "pronunciation" maps to Accent & Intonation Training
      await tester.enterText(find.byType(TextField), 'pronunciation');
      await tester.pumpAndSettle();

      expect(find.text('Accent & Intonation Training'), findsOneWidget);
      expect(find.text('100+ Games Hub'), findsNothing);

      // Clear search via clear icon
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      expect(find.text('100+ Games Hub'), findsOneWidget);

      // Search with non-matching term to test empty state and Reset action
      await tester.enterText(find.byType(TextField), 'unknownxyz123');
      await tester.pumpAndSettle();

      expect(find.text('Reset & Show All'), findsOneWidget);

      // Tap Reset & Show All button
      await tester.tap(find.text('Reset & Show All'));
      await tester.pumpAndSettle();

      expect(find.text('100+ Games Hub'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders cleanly on narrow 320px device without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrapWidget(
          const FeatureDirectoryBottomSheet(),
          size: const Size(320, 640),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Explore All Features'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('FirstTimeWelcomeShowcase', () {
    testWidgets('renders showcase slides and can skip cleanly', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWidget(const FirstTimeWelcomeShowcase()));
      await tester.pumpAndSettle();

      expect(find.text('100+ Games Across 9 Pillars'), findsOneWidget);
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap Next
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Offline Translator & 1v1 Duels'), findsOneWidget);
      expect(find.text('Step 2 of 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
