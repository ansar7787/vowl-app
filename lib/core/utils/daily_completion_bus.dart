import 'package:flutter/foundation.dart';

/// Lightweight core broadcast bus notifying dashboard subscribers whenever
/// a daily quest sequence or Daily Words session finishes.
///
/// Extracted from UI widgets so BLoCs, pages, and cards communicate cleanly
/// without importing presentation components.
class DailyCompletionBus {
  const DailyCompletionBus._();

  /// Monotonically incremented whenever a daily learning habit completes.
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  /// Emits a completion tick to all listening home/dashboard widgets.
  static void notifyCompleted() {
    notifier.value++;
  }
}
