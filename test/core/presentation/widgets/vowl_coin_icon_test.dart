import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';

void main() {
  Widget wrap(Widget child, {ThemeMode mode = ThemeMode.light}) {
    return MaterialApp(
      themeMode: mode,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('renders single coin variant cleanly in light and dark modes', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const VowlCoinIcon(size: 18)));
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      wrap(const VowlCoinIcon(size: 28, showShadow: true), mode: ThemeMode.dark),
    );
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders stacked and monochrome variants without exceptions', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const VowlCoinIcon.stack(size: 24, showShadow: true)),
    );
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      wrap(const VowlCoinIcon(size: 16, color: Colors.white), mode: ThemeMode.dark),
    );
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      wrap(const VowlCoinIcon(size: 12), mode: ThemeMode.light),
    );
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      wrap(const VowlCoinIcon(size: 56, showShadow: true), mode: ThemeMode.dark),
    );
    expect(find.byType(VowlCoinIcon), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
