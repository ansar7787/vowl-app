import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/utils/daily_completion_bus.dart';

void main() {
  test('DailyCompletionBus increments notifier on notifyCompleted', () {
    final before = DailyCompletionBus.notifier.value;
    int notifications = 0;
    void listener() => notifications++;

    DailyCompletionBus.notifier.addListener(listener);
    addTearDown(() => DailyCompletionBus.notifier.removeListener(listener));

    DailyCompletionBus.notifyCompleted();
    expect(notifications, equals(1));
    expect(DailyCompletionBus.notifier.value, equals(before + 1));
  });
}
