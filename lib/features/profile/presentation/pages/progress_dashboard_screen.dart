import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/profile/presentation/widgets/report_category_mastery_card.dart';
import 'package:vowl/features/profile/presentation/widgets/report_continue_learning_section.dart';
import 'package:vowl/features/profile/presentation/widgets/report_mastery_hero_card.dart';

/// Clean-White Swiss Bento Curriculum Learning Report (`/progress-dashboard`).
class ProgressDashboardScreen extends StatelessWidget {
  const ProgressDashboardScreen({super.key});

  void _navigateBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.canPop() ? context.pop() : context.go(AppRouter.profileRoute);
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state.user;
          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: context.tr('common.back', fallback: 'Back'),
                        child: Material(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _navigateBack(context),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: tokens.border),
                              ),
                              child: Icon(
                                isRtl
                                    ? Icons.arrow_forward_ios_rounded
                                    : Icons.arrow_back_ios_new_rounded,
                                size: 16,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.tr(
                            'profile.learning_report',
                            fallback: 'Learning Report',
                          ),
                          softWrap: true,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                      if (user != null)
                        Material(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => GoRouter.maybeOf(context)
                                ?.push(AppRouter.adventureXPRoute),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: tokens.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(LucideIcons.zap, size: 13, color: indigoAccent),
                                  const SizedBox(width: 4),
                                  Text(
                                    context.tr(
                                      'adventure.xp_log_link',
                                      fallback: 'XP Log',
                                    ),
                                    style: textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: indigoAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: user == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              context.tr(
                                'report.sign_in_prompt',
                                fallback:
                                    'Sign in to view your curriculum mastery report.',
                              ),
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          color: indigoAccent,
                          onRefresh: () async {
                            context.read<AuthBloc>().add(const AuthRefreshUser());
                            await Future<void>.delayed(
                              const Duration(milliseconds: 300),
                            );
                          },
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 680),
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  MediaQuery.paddingOf(context).bottom + 32,
                                ),
                                children: [
                                  ReportMasteryHeroCard(user: user),
                                  const SizedBox(height: 14),
                                  ReportCategoryMasteryCard(user: user),
                                  const SizedBox(height: 14),
                                  ReportContinueLearningSection(user: user),
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
