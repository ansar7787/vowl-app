import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';

class _MockLocaleService extends Mock implements LocaleService {}

void main() {
  late _MockLocaleService mockLocale;

  setUp(() {
    mockLocale = _MockLocaleService();
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    di.sl.registerSingleton<LocaleService>(mockLocale);
  });

  tearDown(() {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
  });

  test('countGameplayStars sums level stars and excludes magic_stars/chests', () {
    const user = UserEntity(
      id: 'u1',
      email: 'a@b.com',
      starRatings: {
        'flashcards': {'1': 3, '2': 2, 'magic_stars': 10, 'claimed_chests': 1},
        'grammarQuest': {'1': 3},
      },
    );
    expect(ProfileRankHelper.countGameplayStars(user), 8);
  });

  test('resolveTopSkill picks category with highest completed level ratio', () {
    const user = UserEntity(
      id: 'u1',
      email: 'a@b.com',
      completedLevels: {
        'storyBuilder': [1, 2, 3, 4],
        'flashcards': [1],
      },
    );
    final top = ProfileRankHelper.resolveTopSkill(user);
    expect(top.categoryId, 'elite_mastery');
    expect(top.percent, greaterThan(0));
  });

  test('resolveTrophySummary counts claimed & unlocked badges accurately', () {
    const user = UserEntity(
      id: 'u1',
      email: 'a@b.com',
      totalExp: 2500, // level 11
      badges: ['bronze_wings'],
    );
    final summary = ProfileRankHelper.resolveTrophySummary(user);
    expect(summary.earned, greaterThanOrEqualTo(1));
    expect(summary.total, greaterThan(summary.earned));
    expect(summary.nextTarget, isNotNull);
  });
}
