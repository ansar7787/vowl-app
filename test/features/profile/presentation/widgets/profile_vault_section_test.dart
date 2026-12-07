import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_vault_section.dart';

class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHapticService;

  final testUserZeroReferrals = UserEntity(
    id: 'user_vault_0',
    email: 'zero@vowl.app',
    displayName: 'Zero Referral Hero',
    referralCode: 'VOWL-ZERO',
    totalReferralsCount: 0,
    coins: 50,
  );

  final testUserWithReferrals = UserEntity(
    id: 'user_vault_3',
    email: 'three@vowl.app',
    displayName: 'Referral Master',
    referralCode: 'VOWL-PRO',
    totalReferralsCount: 3,
    coins: 350,
  );

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockHapticService = MockHapticService();
    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockHapticService.success()).thenAnswer((_) async {});

    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerSingleton<HapticService>(mockHapticService);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
  });

  Widget buildSubject({required UserEntity user}) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: SingleChildScrollView(child: ProfileVaultSection(user: user)),
          ),
        ),
      ],
    );

    return ScreenUtilInit(
      designSize: const Size(393, 852),
      builder: (context, _) => MaterialApp.router(
        routerConfig: router,
      ),
    );
  }

  group('ProfileVaultSection Invite & Earn and Monthly Cup Tests', () {
    testWidgets('renders short 1-line invite subtitle with Lucide coins icon', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(user: testUserZeroReferrals));
      await tester.pumpAndSettle();

      // Invite & Earn Header
      expect(find.text('INVITE & EARN'), findsOneWidget);
      expect(find.text('Invite Friends, Earn VIP'), findsOneWidget);

      // Short 1-line subtitle rich text containing coin icon
      expect(find.textContaining('You both get +100'), findsOneWidget);
      expect(find.textContaining('& 1 Day VIP'), findsOneWidget);
      expect(find.byType(VowlCoinIcon), findsWidgets);

      // Verify old long multi-line copy is NOT present
      expect(find.textContaining('when they join'), findsNothing);
    });

    testWidgets('monthly cup displays without arrow for zero referrals', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(user: testUserZeroReferrals));
      await tester.pumpAndSettle();

      // Monthly Cup without arrow
      expect(find.text('Monthly Cup'), findsOneWidget);
      expect(find.text('Monthly Cup →'), findsNothing);
      expect(find.textContaining('→'), findsNothing);
    });

    testWidgets('monthly cup displays without arrow when user has referrals', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(user: testUserWithReferrals));
      await tester.pumpAndSettle();

      // Joined Cup without arrow
      expect(find.text('3 Joined • Cup'), findsOneWidget);
      expect(find.text('3 Joined • Cup →'), findsNothing);
      expect(find.textContaining('→'), findsNothing);
    });

    testWidgets(
      'does not render or copy fake VOWL-HERO code when user referralCode is null or empty',
      (tester) async {
        final noCodeUser = UserEntity(
          id: 'user_no_code',
          email: 'nocode@vowl.app',
          displayName: 'New Hero',
          referralCode: null,
          totalReferralsCount: 0,
        );

        await tester.pumpWidget(buildSubject(user: noCodeUser));
        await tester.pumpAndSettle();

        expect(find.text('VOWL-HERO'), findsNothing);
        expect(find.text('Tap Hub to activate'), findsOneWidget);
        expect(find.text('Get Code'), findsOneWidget);
      },
    );

    testWidgets(
      'golden keys card renders white key icon and count on rich amber gradient',
      (tester) async {
        final keysUser = UserEntity(
          id: 'user_keys_7',
          email: 'keys@vowl.app',
          displayName: 'Key Holder',
          isPremium: false,
          keys: 7,
          coins: 500,
        );

        await tester.pumpWidget(buildSubject(user: keysUser));
        await tester.pumpAndSettle();

        final keyIcon = tester.widget<Icon>(find.byIcon(Icons.key_rounded));
        expect(keyIcon.color, equals(Colors.white));

        final countText = tester.widget<Text>(find.text('7'));
        expect(countText.style?.color, equals(Colors.white));
      },
    );
  });
}
