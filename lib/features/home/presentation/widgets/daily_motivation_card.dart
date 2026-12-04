import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_buddy_badge.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/home/presentation/widgets/bento_arena.dart';

/// Lifecycle of the daily calendar note content.
enum _HootStatus { loading, ready, fallback }

/// Daily editorial card presenting linguistic tips, date-reading notes, and
/// contextual curriculum links at the bottom of the Home dashboard.
///
/// Features:
/// - Loads `assets/curriculum/calendar/vowl_calendar.json` with date-specific,
///   annual, and monthly rotation, refreshing cleanly at midnight and resume.
/// - Maps every calendar theme/title accurately to a real [QuestType] pillar
///   (Grammar, Reading, Roleplay, Vocabulary, etc.) instead of falling through
///   to dead branches.
/// - Aligns with Vowl's `22.r` geometry, [AppColorTokens] (`context.tokens`),
///   `>= 10.5.sp` typography, WCAG-AA dark/light contrast, RTL directionality,
///   and shared [ShimmerLoading] placeholders.
class DailyMotivationCard extends StatefulWidget {
  /// Creates a [DailyMotivationCard].
  const DailyMotivationCard({super.key});

  /// Resolves the calendar topic title/body into a real curriculum [QuestType].
  ///
  /// Covers explicit skill names first, then every monthly, annual, and
  /// date-specific theme from `vowl_calendar.json`, defaulting to
  /// [QuestType.reading] for date-comprehension trivia.
  @visibleForTesting
  static QuestType resolveTargetCategory(String title, [String body = '']) {
    final normalizedTitle = title.toLowerCase();
    final normalizedBody = body.toLowerCase();

    if (normalizedTitle.contains('vocabulary') ||
        normalizedTitle.contains('word') ||
        normalizedTitle.contains('short form') ||
        normalizedTitle.contains('abbreviation')) {
      return QuestType.vocabulary;
    }
    if (normalizedTitle.contains('grammar') ||
        normalizedTitle.contains('format') ||
        normalizedTitle.contains('rule') ||
        normalizedTitle.contains('order') ||
        normalizedTitle.contains('day or month') ||
        normalizedTitle.contains('date vs weekday') ||
        normalizedTitle.contains('weekday and date') ||
        normalizedTitle.contains('relative date') ||
        normalizedTitle.contains('update the year') ||
        normalizedTitle.contains('dates and days')) {
      return QuestType.grammar;
    }
    if (normalizedTitle.contains('counting') ||
        normalizedTitle.contains('deadline')) {
      return QuestType.reading;
    }
    if (normalizedTitle.contains('roleplay') ||
        normalizedTitle.contains('conversation') ||
        normalizedTitle.contains('appointment') ||
        normalizedTitle.contains('school and work') ||
        normalizedTitle.contains('conflict') ||
        normalizedTitle.contains('recurring') ||
        normalizedTitle.contains('planning') ||
        normalizedTitle.contains('thursday')) {
      return QuestType.roleplay;
    }
    if (normalizedTitle.contains('writing') ||
        normalizedTitle.contains('write') ||
        normalizedTitle.contains('comma')) {
      return QuestType.writing;
    }
    if (normalizedTitle.contains('speaking') ||
        normalizedTitle.contains('speak')) {
      return QuestType.speaking;
    }
    if (normalizedTitle.contains('listening') ||
        normalizedTitle.contains('listen')) {
      return QuestType.listening;
    }
    if (normalizedTitle.contains('accent') ||
        normalizedTitle.contains('pronunciation')) {
      return QuestType.accent;
    }
    if (normalizedTitle.contains('reading') ||
        normalizedTitle.contains('month') ||
        normalizedTitle.contains('week') ||
        normalizedTitle.contains('year') ||
        normalizedTitle.contains('date') ||
        normalizedTitle.contains('day') ||
        normalizedTitle.contains('calendar')) {
      return QuestType.reading;
    }

    if (normalizedBody.contains('short form') ||
        normalizedBody.contains('meaning')) {
      return QuestType.vocabulary;
    }
    if (normalizedBody.contains('comma') ||
        normalizedBody.contains('capital letter')) {
      return QuestType.grammar;
    }

    return QuestType.reading;
  }

  @override
  State<DailyMotivationCard> createState() => _DailyMotivationCardState();
}

class _DailyMotivationCardState extends State<DailyMotivationCard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final ValueNotifier<String?> _hootTitle = ValueNotifier(null);
  final ValueNotifier<String?> _hootText = ValueNotifier(null);
  final ValueNotifier<_HootStatus> _status = ValueNotifier(_HootStatus.loading);

  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;

  String? _loadedDay;
  Timer? _midnightTimer;

  static const String _fallbackQuote =
      "A day name and a date are different things: 'Monday' is the weekday, "
      "and 'March 9' tells you which Monday.";
  static const String _fallbackTitle = 'Calendar Tip';

  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadDailyHoot();
      _scheduleMidnightRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    _entranceController.dispose();
    _hootTitle.dispose();
    _hootText.dispose();
    _status.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshIfDayChanged();
      _scheduleMidnightRefresh();
    }
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  void _refreshIfDayChanged() {
    if (!mounted || _loadedDay == _todayKey()) return;
    _entranceController.reset();
    _loadDailyHoot();
    setState(() {});
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      () {
        if (!mounted) return;
        _refreshIfDayChanged();
        _scheduleMidnightRefresh();
      },
    );
  }

  String _formatToday(String locale, DateTime now) {
    try {
      return intl.DateFormat('EEEE, d MMM', locale).format(now);
    } catch (_) {
      return intl.DateFormat('EEEE, d MMM', 'en').format(now);
    }
  }

  void _revealContent() {
    if (!mounted) return;
    if (VowlMotion.shouldReduceMotion(context)) {
      _entranceController.value = 1.0;
    } else {
      _entranceController.forward();
    }
  }

  @visibleForTesting
  static int resolveMessageIndex(DateTime date, int messageCount) {
    if (messageCount <= 0) return 0;
    final int dayOfMonth = date.day - 1;
    return (date.year * 31 + dayOfMonth) % messageCount;
  }

  Future<void> _loadDailyHoot() async {
    try {
      final assetBundle = mounted ? DefaultAssetBundle.of(context) : rootBundle;
      final String jsonString = await assetBundle.loadString(
        'assets/curriculum/calendar/vowl_calendar.json',
      );
      final Map<String, dynamic> data = json.decode(jsonString);

      final now = DateTime.now();
      _loadedDay = '${now.year}-${now.month}-${now.day}';

      String two(int v) => v.toString().padLeft(2, '0');
      final String monthKey = two(now.month);
      final String dateKey = '$monthKey-${two(now.day)}';
      final String specificKey = '${now.year}-$dateKey';

      String? title;
      String? text;

      if (data['specific']?[specificKey] != null) {
        title = data['specific'][specificKey]['title'] as String?;
        text = data['specific'][specificKey]['text'] as String?;
      } else if (data['annual']?[dateKey] != null) {
        title = data['annual'][dateKey]['title'] as String?;
        text = data['annual'][dateKey]['text'] as String?;
      } else if (data['monthly'] != null) {
        final monthData = data['monthly'][monthKey];
        if (monthData != null) {
          title = monthData['theme'] as String?;
          final List<dynamic> messages = monthData['messages'] ?? [];
          if (messages.isNotEmpty) {
            final index = resolveMessageIndex(now, messages.length);
            text = messages[index] as String;
          }
        }
      }

      if (!mounted) return;
      final bool foundNothing = title == null && text == null;
      _hootTitle.value = title ?? _fallbackTitle;
      _hootText.value = (text == null || text.isEmpty) ? _fallbackQuote : text;
      _status.value = foundNothing ? _HootStatus.fallback : _HootStatus.ready;
      _revealContent();
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint(
          'DailyMotivationCard: failed to load hoot content: $e\n$stack',
        );
      }
      if (!mounted) return;
      _hootTitle.value = _fallbackTitle;
      _hootText.value = _fallbackQuote;
      _status.value = _HootStatus.fallback;
      _revealContent();
    }
  }

  Color _accessibleAccent(Color base, bool isDark) {
    final hsl = HSLColor.fromColor(base);
    if (isDark) {
      return hsl
          .withLightness(math.max(hsl.lightness, 0.72))
          .withSaturation(math.min(hsl.saturation, 0.85))
          .toColor();
    }
    return hsl.withLightness(math.min(hsl.lightness, 0.36)).toColor();
  }

  String _localizedCategoryDisplay(BuildContext context, QuestType type) {
    final key = type == QuestType.eliteMastery ? 'elite' : type.name;
    final fallback = BentoArena.formatCategoryTitle(type);
    final raw = context.tr('categories.$key', fallback: fallback).trim();
    if (raw.isEmpty) return fallback;
    return raw
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  void _triggerSelectionHaptic() {
    try {
      di.sl<HapticService>().selection();
    } catch (_) {
      HapticFeedback.lightImpact();
    }
  }

  void _handleNavigation(QuestType targetCategory) {
    _triggerSelectionHaptic();
    context.push(
      '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(targetCategory.name)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_hootTitle, _hootText, _status]),
      builder: (context, _) {
        final tokens = context.tokens;
        final isDark = context.isDark;
        final isMidnight = context.isMidnight;
        final cardBorderColor = isMidnight
            ? Colors.white.withValues(alpha: 0.12)
            : (isDark ? Colors.white.withValues(alpha: 0.08) : tokens.border);

        final cardDecoration = BoxDecoration(
          color: tokens.surface,
          gradient: isDark
              ? LinearGradient(
                  colors: isMidnight
                      ? const [Color(0xFF0B0F19), Color(0xFF060910)]
                      : const [Color(0xFF131A29), Color(0xFF0D1320)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(color: cardBorderColor, width: 1.0),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
          ],
        );

        if (_status.value == _HootStatus.loading) {
          return RepaintBoundary(
            child: _buildCardSkeleton(cardDecoration),
          );
        }

        final isRtl = Directionality.of(context) == TextDirection.rtl;
        final locale = Localizations.localeOf(context).toString();
        final now = DateTime.now();
        final dateString = _formatToday(locale, now);
        final title = _hootTitle.value ?? _fallbackTitle;
        final noteText = _hootText.value ?? _fallbackQuote;

        final targetCategory = DailyMotivationCard.resolveTargetCategory(
          title,
          noteText,
        );
        final baseCategoryColor = CategoryColors.forCategory(
          targetCategory.name,
        );
        final accentColor = _accessibleAccent(baseCategoryColor, isDark);

        final practiceWord = context.tr(
          'antonym_search_ui.practice_title',
          fallback: 'Practice',
        );
        final categoryDisplay = _localizedCategoryDisplay(
          context,
          targetCategory,
        );
        final ctaLabel = '$practiceWord $categoryDisplay';
        final footerNoteLabel = context.tr(
          'home.hoot_of_wisdom',
          fallback: 'Hoot of Wisdom',
        );

        return RepaintBoundary(
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _handleNavigation(targetCategory),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.r),
                decoration: cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. Header Row: Date & Topic Pill (both overflow-guarded)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 13.5.r,
                                color: tokens.textSecondary,
                              ),
                              SizedBox(width: 6.w),
                              Flexible(
                                child: Text(
                                  dateString,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textSecondary,
                                    letterSpacing: -0.1,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Flexible(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.5.w,
                              vertical: 3.5.h,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(
                                alpha: isDark ? 0.16 : 0.09,
                              ),
                              borderRadius: BorderRadius.circular(100.r),
                              border: Border.all(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.32 : 0.22,
                                ),
                                width: 1.r,
                              ),
                            ),
                            child: AutoSizeText(
                              title.toUpperCase(),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w800,
                                color: accentColor,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              minFontSize: 9,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 12.h),

                    // 2. Editorial Note Body
                    FadeTransition(
                      opacity: _fadeIn,
                      child: Text(
                        noteText,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                          color: tokens.textPrimary,
                        ),
                        softWrap: true,
                      ),
                    ),

                    SizedBox(height: 14.h),

                    // 3. Footer Row: Companion Mascot Identity & Category CTA
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Semantics(
                                button: true,
                                label: context.tr(
                                  'home.mascot_semantics_label',
                                  fallback: 'Companion mascot: {0}',
                                  args: [footerNoteLabel],
                                ),
                                child: VowlBuddyBadge(
                                  size: 26.r,
                                  mascotSize: 19.r,
                                  onTap: () {
                                    _triggerSelectionHaptic();
                                    context.push(AppRouter.vowlMascotRoute);
                                  },
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Flexible(
                                child: Text(
                                  footerNoteLabel,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Semantics(
                          button: true,
                          label: '$ctaLabel. $title.',
                          child: ScaleButton(
                            onTap: () => _handleNavigation(targetCategory),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 11.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.16 : 0.09,
                                ),
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: accentColor.withValues(
                                    alpha: isDark ? 0.32 : 0.22,
                                  ),
                                  width: 1.r,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      ctaLabel,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 11.5.sp,
                                        fontWeight: FontWeight.w800,
                                        color: accentColor,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  SizedBox(width: 4.w),
                                  Icon(
                                    isRtl
                                        ? Icons.arrow_back_ios_new_rounded
                                        : Icons.arrow_forward_ios_rounded,
                                    size: 10.5.r,
                                    color: accentColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Full-card skeleton mirroring the loaded header, 3-line editorial note,
  /// companion badge, and practice pill so nothing flashes fallback text.
  Widget _buildCardSkeleton(BoxDecoration cardDecoration) {
    return ExcludeSemantics(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.r),
        decoration: cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header skeleton: Calendar icon + date bar | Topic pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShimmerLoading.rounded(
                      width: 14.r,
                      height: 14.r,
                      borderRadius: 4,
                    ),
                    SizedBox(width: 6.w),
                    ShimmerLoading.rounded(
                      width: 104.w,
                      height: 13.h,
                      borderRadius: 6,
                    ),
                  ],
                ),
                ShimmerLoading.rounded(
                  width: 92.w,
                  height: 22.h,
                  borderRadius: 100,
                ),
              ],
            ),
            SizedBox(height: 14.h),

            // 3-line editorial body skeleton matching 13.5sp / 1.45 line height
            ShimmerLoading.rounded(
              width: double.infinity,
              height: 14.h,
              borderRadius: 6,
            ),
            SizedBox(height: 7.h),
            ShimmerLoading.rounded(
              width: double.infinity,
              height: 14.h,
              borderRadius: 6,
            ),
            SizedBox(height: 7.h),
            ShimmerLoading.rounded(
              width: 185.w,
              height: 14.h,
              borderRadius: 6,
            ),
            SizedBox(height: 16.h),

            // Footer skeleton: Buddy circle + note label | Practice CTA pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShimmerLoading.circular(width: 26.r, height: 26.r),
                    SizedBox(width: 8.w),
                    ShimmerLoading.rounded(
                      width: 96.w,
                      height: 12.h,
                      borderRadius: 6,
                    ),
                  ],
                ),
                ShimmerLoading.rounded(
                  width: 112.w,
                  height: 28.h,
                  borderRadius: 10,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
