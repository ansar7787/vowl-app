import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/coin_ledger_localizer.dart';

void main() {
  test('computeWeeklyCashflow sums earned, spent, net and ratio over last 7 days', () {
    final now = DateTime(2026, 12, 20, 12);
    final user = UserEntity(
      id: 'u1',
      email: 'a@b.com',
      coinHistory: [
        {'titleKey': 'coin_history.ad_reward', 'amount': 200, 'isEarned': true, 'date': now.subtract(const Duration(days: 1)).toIso8601String()},
        {'titleKey': 'coin_history.purchased_hint_pack', 'amount': -50, 'isEarned': false, 'date': now.subtract(const Duration(days: 2)).toIso8601String()},
        {'titleKey': 'coin_history.daily_gift', 'amount': 999, 'isEarned': true, 'date': now.subtract(const Duration(days: 10)).toIso8601String()},
      ],
    );

    final cashflow = CoinLedgerLocalizer.computeWeeklyCashflow(user, now: now);
    expect(cashflow.earned, 200);
    expect(cashflow.spent, 50);
    expect(cashflow.net, 150);
    expect(cashflow.earnedRatio, closeTo(0.8, 0.001));
  });

  test('filterHistory accurately filters All, Earned and Spent entries', () {
    final history = [
      {'titleKey': 'coin_history.ad_reward', 'amount': 20, 'isEarned': true},
      {'titleKey': 'coin_history.purchased_hint_pack', 'amount': -200, 'isEarned': false},
      {'titleKey': 'coin_history.daily_chest', 'amount': 50},
    ];
    expect(CoinLedgerLocalizer.filterHistory(history, CoinLedgerFilter.all).length, 3);
    expect(CoinLedgerLocalizer.filterHistory(history, CoinLedgerFilter.earned).length, 2);
    expect(CoinLedgerLocalizer.filterHistory(history, CoinLedgerFilter.spent).length, 1);
  });
}
