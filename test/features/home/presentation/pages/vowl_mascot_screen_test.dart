import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/home/presentation/pages/vowl_mascot_screen.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

class MockProfileBloc extends Mock implements ProfileBloc {}

class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockProfileBloc mockProfileBloc;
  late MockHapticService mockHaptics;

  const baseUser = UserEntity(
    id: 'user_nest',
    email: 'nest@vowl.app',
    displayName: 'Studio Learner',
    coins: 1000,
    vowlMascot: 'vowl_prime',
    vowlOwnedMascots: ['vowl_prime', 'silver_wing'],
    vowlOwnedAccessories: ['scholar_cap', 'red_scarf'],
    vowlEquippedAccessories: {AccessorySlot.head: 'scholar_cap'},
  );

  setUpAll(() {
    registerFallbackValue(const ProfileUpdateVowlMascotRequested('vowl_prime'));
    registerFallbackValue(const ProfileBuyVowlMascotRequested('night_bat', 800));
    registerFallbackValue(const ProfileEquipVowlAccessoryRequested(null));
    registerFallbackValue(const ProfileBuyVowlAccessoryRequested('bowtie', 650));
    registerFallbackValue(const ProfileClearPurchaseFeedback());
    registerFallbackValue(const AuthUpdateUserPreferencesRequested());
  });

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockAuthBloc = MockAuthBloc();
    mockProfileBloc = MockProfileBloc();
    mockHaptics = MockHapticService();

    when(() => mockHaptics.selection()).thenAnswer((_) async {});
    when(() => mockHaptics.light()).thenAnswer((_) async {});
    when(() => mockHaptics.success()).thenAnswer((_) async {});
    when(() => mockHaptics.error()).thenAnswer((_) async {});

    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerSingleton<HapticService>(mockHaptics);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(baseUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockProfileBloc.state).thenReturn(const ProfileState());
    when(() => mockProfileBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() {
    CustomSnackBar.resetDebounce();
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
  });

  Widget buildSubject({
    ThemeData? theme,
    Size size = const Size(412, 915),
    TextDirection textDirection = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    // ScreenUtilInit wraps only so shared legacy CustomSnackBar (queued in
    // Section 20) can mount error/coin-shortage toasts; Studio UI uses dp.
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, child) => child!,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: textDirection,
          child: MaterialApp(
            theme: theme ?? AppTheme.lightTheme,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: mockAuthBloc),
                BlocProvider<ProfileBloc>.value(value: mockProfileBloc),
              ],
              child: const VowlMascotScreen(),
            ),
          ),
        ),
      ),
    );
  }

  group('Clean-Slate VowlMascotScreen Studio', () {
    testWidgets('renders pinned stage, real counts, and zero anti-patterns', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Vowl Nest'), findsOneWidget);
      expect(find.text('1,000'), findsOneWidget);
      expect(
        find.text('Buddies (2/${VowlAssets.mascotMap.length})'),
        findsOneWidget,
      );
      expect(
        find.text('Gear (2/${VowlAssets.accessoryMap.length})'),
        findsOneWidget,
      );
      expect(find.text('Ollie'), findsAtLeastNWidgets(1));
      expect(find.text('Reset'), findsOneWidget);
      expect(find.byType(VowlTactileCard), findsNothing);
    });

    testWidgets('tapping buddy stage cycles expressions and Reset unequips gear', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Tap to react'), findsOneWidget);
      await tester.tap(find.text('Tap to react'));
      await tester.pump();
      expect(find.text('Happy'), findsOneWidget);

      await tester.tap(find.text('Happy'));
      await tester.pump();
      expect(find.text('Thinking'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pump();
      verify(
        () => mockProfileBloc.add(const ProfileEquipVowlAccessoryRequested(null)),
      ).called(1);
    });

    testWidgets('selects owned buddy and shows coin shortage on locked buddy', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sky'));
      await tester.pump();
      verify(
        () => mockProfileBloc.add(
          const ProfileUpdateVowlMascotRequested('silver_wing'),
        ),
      ).called(1);

      // Pump past 3s safety lock
      await tester.pump(const Duration(seconds: 4));

      await tester.ensureVisible(find.text('Bea'));
      await tester.tap(find.text('Bea'));
      await tester.pump();
      expect(
        find.text('Need 500 more Coins to unlock this buddy.'),
        findsOneWidget,
      );
    });

    testWidgets('switches to Gear tab, filters slots, and equips owned gear', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(
        find.text('Gear (2/${VowlAssets.accessoryMap.length})'),
      );
      await tester.pumpAndSettle();

      // Studio header remains pinned above scrolled Gear boutique
      expect(find.text('Tap to react'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('slot_filter_neck')));
      await tester.pumpAndSettle();

      expect(find.text('Red Scarf'), findsOneWidget);
      expect(find.text('Grad Cap'), findsNothing);

      await tester.tap(find.text('Red Scarf'));
      await tester.pump();
      await tester.pumpAndSettle();
      verify(
        () => mockProfileBloc.add(
          const ProfileEquipVowlAccessoryRequested('red_scarf'),
        ),
      ).called(1);
    });

    testWidgets('opens rename dialog and dispatches custom buddy nickname', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text('EDIT'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Nova');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      verify(
        () => mockAuthBloc.add(
          const AuthUpdateUserPreferencesRequested(
            buddyNickname: 'Nova',
            clearBuddyNickname: false,
            buddyNicknameTargetMascotId: 'vowl_prime',
          ),
        ),
      ).called(1);
    });

    testWidgets('adapts to Dark, Midnight, 320px RTL scaled, and Tablet', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(theme: AppTheme.darkTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildSubject(theme: AppTheme.midnightTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        buildSubject(
          size: const Size(320, 568),
          textDirection: TextDirection.rtl,
          textScale: 1.4,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildSubject(size: const Size(800, 1280)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
