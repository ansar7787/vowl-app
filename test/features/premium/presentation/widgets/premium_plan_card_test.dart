import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/premium/domain/entities/subscription_plan.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_plan_card.dart';

void main() {
  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
  });

  Widget wrap(SubscriptionPlan plan, {bool isSelected = false}) {
    return ScreenUtilInit(
      designSize: const Size(393, 852),
      builder: (context, _) => MaterialApp(
        theme: ThemeData.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: PremiumPlanCard(
              plan: plan,
              isSelected: isSelected,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'renders crisp white label text inside MOST POPULAR, BEST VALUE, and FESTIVE OFFER badges with accessible pill contrast',
    (tester) async {
      const festivePlan = SubscriptionPlan(
        id: 'festive',
        name: 'Festive Special',
        price: 799,
        oldPrice: 1799,
        days: 365,
        tag: 'FESTIVE OFFER',
        color: '#F59E0B',
        displayOrder: 0,
      );
      await tester.pumpWidget(wrap(festivePlan, isSelected: true));
      await tester.pumpAndSettle();

      final festiveText = tester.widget<Text>(find.text('FESTIVE OFFER'));
      expect(festiveText.style?.color, Colors.white);

      final pillContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('FESTIVE OFFER'),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = pillContainer.decoration as BoxDecoration;
      expect(decoration.color!.computeLuminance(), lessThanOrEqualTo(0.24));

      const popularPlan = SubscriptionPlan(
        id: 'monthly',
        name: 'Monthly',
        price: 129,
        oldPrice: 199,
        days: 30,
        tag: 'MOST POPULAR',
        color: '#6366F1',
        displayOrder: 1,
      );
      await tester.pumpWidget(wrap(popularPlan));
      await tester.pumpAndSettle();

      final popularText = tester.widget<Text>(find.text('MOST POPULAR'));
      expect(popularText.style?.color, Colors.white);
    },
  );

  testWidgets(
    'renders accurate daily and monthly pricing breakdown on yearly plan without chai copy',
    (tester) async {
      const yearlyPlan = SubscriptionPlan(
        id: 'yearly',
        name: 'Yearly',
        price: 999,
        oldPrice: 1799,
        days: 365,
        tag: 'BEST VALUE',
        color: '#10B981',
        displayOrder: 2,
      );

      await tester.pumpWidget(wrap(yearlyPlan, isSelected: true));
      await tester.pumpAndSettle();

      final bestValueText = tester.widget<Text>(find.text('BEST VALUE'));
      expect(bestValueText.style?.color, Colors.white);

      expect(find.textContaining('/day'), findsOneWidget);
      expect(find.textContaining('/month'), findsOneWidget);
      expect(find.textContaining('83'), findsOneWidget);
      expect(find.textContaining('chai'), findsNothing);
    },
  );
}
