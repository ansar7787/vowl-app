import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/offline_banner.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/offline_play_gate_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockLocaleService extends Mock implements LocaleService {}

class MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockLocaleService mockLocale;
  late MockAuthBloc mockAuthBloc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    mockLocale = MockLocaleService();
    mockAuthBloc = MockAuthBloc();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      return fallback ?? inv.positionalArguments[0] as String;
    });
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    di.sl.registerLazySingleton<LocaleService>(() => mockLocale);
    if (di.sl.isRegistered<AuthBloc>()) di.sl.unregister<AuthBloc>();
    di.sl.registerLazySingleton<AuthBloc>(() => mockAuthBloc);
    initLocaleServiceReference(mockLocale);

    await OfflinePlayGateService.instance.init();
    OfflinePlayGateService.instance.resetQuotaAfterAd();
  });

  tearDown(() {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<AuthBloc>()) di.sl.unregister<AuthBloc>();
    OfflinePlayGateService.instance.resetQuotaAfterAd();
  });

  Widget buildHarness({
    bool isPremium = false,
    ThemeData? theme,
    Size viewport = const Size(390, 844),
    double textScale = 1.0,
    TextDirection dir = TextDirection.ltr,
  }) {
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        UserEntity(id: 'u1', email: 'u1@vowl.app', isPremium: isPremium),
      ),
    );
    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: MediaQuery(
        data: MediaQueryData(
          size: viewport,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          home: Directionality(
            textDirection: dir,
            child: const Scaffold(body: OfflineBanner()),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'OfflineBanner updates 3/3 -> 2/3 -> 1 left -> 0 left reactively without ScreenUtil',
    (tester) async {
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      expect(find.text('Playing offline · 3/3 plays left'), findsOneWidget);
      expect(find.byIcon(LucideIcons.wifiOff), findsOneWidget);

      OfflinePlayGateService.instance.recordOfflineLevel();
      await tester.pumpAndSettle();
      expect(find.text('Playing offline · 2/3 plays left'), findsOneWidget);

      OfflinePlayGateService.instance.recordOfflineLevel();
      await tester.pumpAndSettle();
      expect(find.text('Offline · 1 play left!'), findsOneWidget);
      expect(find.byIcon(LucideIcons.alertTriangle), findsOneWidget);

      OfflinePlayGateService.instance.recordOfflineLevel();
      await tester.pumpAndSettle();
      expect(find.text('Offline · 0 plays left'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('OfflineBanner hides completely for Premium members', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(isPremium: true));
    await tester.pumpAndSettle();

    expect(find.textContaining('Offline'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'OfflineBanner opens Swiss Bento quota sheet cleanly on 320x568 Midnight 2.0x RTL',
    (tester) async {
      await tester.pumpWidget(
        buildHarness(
          theme: AppTheme.midnightTheme,
          viewport: const Size(320, 568),
          textScale: 2.0,
          dir: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Playing offline · 3/3 plays left'));
      await tester.pumpAndSettle();

      expect(find.text('Offline Free Plays'), findsOneWidget);
      expect(find.text('3 of 3 free offline plays left'), findsOneWidget);
      expect(find.text('Check Network'), findsOneWidget);
      expect(find.text('View Premium'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
