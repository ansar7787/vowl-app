import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/continue_learning_helpers.dart';
import 'package:vowl/features/home/presentation/widgets/home_duel_word_bank_pair.dart';
import 'package:vowl/features/home/presentation/widgets/home_quick_practice_cards.dart';
import 'package:vowl/features/home/presentation/widgets/home_skill_practice_selector.dart';

/// Home's lower Clean Swiss Bento hub placing the `1v1 Word Duel | Word Bank`
/// pair on top, followed by personalized `Skill Practice` (`All 100 ›` pushing
/// [AppRouter.allGamesRoute] so Back always returns cleanly to Home).
/// Memoizes the 100-game recommendation pass so coins/XP rebuilds stay 0-cost.
class HomeQuickPracticeStrip extends StatefulWidget {
  final UserEntity user;

  const HomeQuickPracticeStrip({super.key, required this.user});

  @override
  State<HomeQuickPracticeStrip> createState() => _HomeQuickPracticeStripState();
}

class _HomeQuickPracticeStripState extends State<HomeQuickPracticeStrip> {
  List<SkillScenario> _scenarios = const [];
  String? _cacheSig;

  void _syncScenariosIfNeeded() {
    final now = DateTime.now();
    final dayKey = '${now.year}-${now.month}-${now.day}';
    final localeTag = Localizations.maybeLocaleOf(context)?.toLanguageTag() ?? 'en';
    final u = widget.user;
    final sig =
        '$dayKey|$localeTag|${u.id}|${u.totalLevelsCompleted}|${u.skillTier}|${u.completedLevels.length}|${u.starRatings.length}';
    if (_cacheSig == sig && _scenarios.isNotEmpty) return;
    _cacheSig = sig;
    _scenarios = HomeSkillPracticeSelector.select(context, u);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncScenariosIfNeeded();
  }

  @override
  void didUpdateWidget(covariant HomeQuickPracticeStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldU = oldWidget.user;
    final newU = widget.user;
    if (oldU.id != newU.id ||
        oldU.totalLevelsCompleted != newU.totalLevelsCompleted ||
        oldU.skillTier != newU.skillTier ||
        oldU.completedLevels != newU.completedLevels ||
        oldU.starRatings != newU.starRatings) {
      _cacheSig = null;
      _syncScenariosIfNeeded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final scenarios = _scenarios;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final singleColumn = constraints.maxWidth < 290 || scale >= 1.45;

          Widget buildPairRow(Widget left, Widget right) {
            if (singleColumn) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [left, const SizedBox(height: 10), right],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: left),
                  const SizedBox(width: 10),
                  Expanded(child: right),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              HomeDuelWordBankPair(user: user, singleColumn: singleColumn),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: indigoInk,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        context.tr(
                          'home.skill_practice_title',
                          fallback: 'Skill Practice',
                        ),
                        softWrap: true,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => context.push(AppRouter.allGamesRoute),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: tokens.border, width: 1.0),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.gamepad2, size: 13.5, color: indigoInk),
                          const SizedBox(width: 4),
                          Text(
                            context.tr('home.all_100_cta', fallback: 'All 100 ›'),
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: indigoInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (scenarios.length >= 2)
                buildPairRow(
                  _buildScenarioTile(context, scenarios[0], isDark, expandBody: !singleColumn),
                  _buildScenarioTile(context, scenarios[1], isDark, expandBody: !singleColumn),
                ),
              if (scenarios.length >= 4) ...[
                const SizedBox(height: 8),
                buildPairRow(
                  _buildScenarioTile(context, scenarios[2], isDark, expandBody: !singleColumn),
                  _buildScenarioTile(context, scenarios[3], isDark, expandBody: !singleColumn),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildScenarioTile(
    BuildContext context,
    SkillScenario scenario,
    bool isDark, {
    required bool expandBody,
  }) {
    final meta = GameHelper.getGameMetadata(
      scenario.subtype,
      level: scenario.nextLevel,
      isDark: isDark,
    );
    final accent = CategoryColors.accessibleAccent(meta.color, isDark: isDark);
    final isUntried = scenario.cleared == 0;
    final progress = scenario.total > 0
        ? (scenario.cleared / scenario.total).clamp(0.0, 1.0)
        : 0.0;
    final toMilestone = isUntried ? 0 : (5 - (scenario.cleared % 5));
    final footerText = isUntried
        ? context.tr('home.quick_start_lv1', fallback: 'Start Lv.1 ›')
        : (toMilestone == 1
              ? context.tr(
                  'home.quick_near_milestone',
                  args: [scenario.nextLevel.toString()],
                  fallback: 'Lv.${scenario.nextLevel} · 1 to ★ ›',
                )
              : context.tr(
                  'home.quick_progress_stars',
                  args: [scenario.nextLevel.toString(), scenario.stars.toString()],
                  fallback: 'Lv.${scenario.nextLevel} · ★ ${scenario.stars} ›',
                ));

    return HomeQuickBentoTile(
      eyebrow: meta.categoryName.toUpperCase(),
      title: meta.title,
      footer: footerText,
      progress: progress,
      accent: accent,
      footerColor: isUntried || toMilestone == 1 ? accent : null,
      tabularFooter: true,
      expandBody: expandBody,
      onTap: () => ContinueLearningHelpers.openLevelMap(
        context,
        ResumeTarget(
          category: scenario.subtype.category,
          subtype: scenario.subtype,
          nextLevel: scenario.nextLevel,
          progressCount: scenario.cleared,
          progressMax: scenario.total,
        ),
      ),
    );
  }
}
