import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_plan_card.dart';

void main() {
  Widget wrap(SubscriptionPlan plan, {bool isSelected = false, String? googlePlayPrice, ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: PremiumPlanCard(
            plan: plan,
            isSelected: isSelected,
            googlePlayPrice: googlePlayPrice,
            onTap: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('renders white label text inside MOST POPULAR, BEST VALUE & FESTIVE OFFER tags with WCAG AA bg', (
    tester,
  ) async {
    const festive = SubscriptionPlan(
      id: 'festive',
      name: 'Festive Special',
      price: 799,
      oldPrice: 1799,
      days: 365,
      tag: 'FESTIVE OFFER',
      color: '#F59E0B',
      displayOrder: 0,
    );
    await tester.pumpWidget(wrap(festive, isSelected: true));
    await tester.pump();

    final festiveText = tester.widget<Text>(find.text('FESTIVE OFFER'));
    expect(festiveText.style?.color, Colors.white);
    final pill = tester.widget<Container>(
      find.ancestor(of: find.text('FESTIVE OFFER'), matching: find.byType(Container)).first,
    );
    final bg = (pill.decoration as BoxDecoration).color!;
    expect((1.05 / (bg.computeLuminance() + 0.05)), greaterThanOrEqualTo(4.5));

    const popular = SubscriptionPlan(
      id: 'monthly',
      name: 'Monthly',
      price: 129,
      oldPrice: 199,
      days: 30,
      tag: 'MOST POPULAR',
      color: '#6366F1',
      displayOrder: 1,
    );
    await tester.pumpWidget(wrap(popular, theme: AppTheme.darkTheme));
    await tester.pump();
    expect(tester.widget<Text>(find.text('MOST POPULAR')).style?.color, Colors.white);
  });

  testWidgets('renders accurate monthly/daily breakdown without chai copy & supports Google Play price', (
    tester,
  ) async {
    const yearly = SubscriptionPlan(
      id: 'yearly',
      name: 'Yearly',
      price: 999,
      oldPrice: 1799,
      days: 365,
      tag: 'BEST VALUE',
      color: '#10B981',
      displayOrder: 2,
    );

    await tester.pumpWidget(wrap(yearly, isSelected: true));
    await tester.pump();

    expect(tester.widget<Text>(find.text('BEST VALUE')).style?.color, Colors.white);
    expect(find.textContaining('/day'), findsOneWidget);
    expect(find.textContaining('/month'), findsOneWidget);
    expect(find.textContaining('82'), findsOneWidget); // 999 / (365/30) ~ 82
    expect(find.textContaining('-44%'), findsOneWidget);
    expect(find.textContaining('chai'), findsNothing);

    await tester.pumpWidget(wrap(yearly, googlePlayPrice: '\$19.99', theme: AppTheme.midnightTheme));
    await tester.pump();
    expect(find.text('\$19.99'), findsOneWidget);
  });
}
