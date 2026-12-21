import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_actions_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_pinned_header.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_widgets.dart';

/// Clean-White Swiss Bento About hub (`/about`, `<= 210` lines).
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String _appVersion = '1.0.0';

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted && info.version.trim().isNotEmpty) {
        setState(() => _appVersion = info.version.trim());
      }
    } catch (_) {}
  }

  void _navigateBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.canPop() ? context.pop() : context.go(AppRouter.settingsRoute);
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final iconAsset = context.isDark
        ? 'assets/images/appstore/app_store_dark.png'
        : 'assets/images/appstore/app_store_light.png';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          SettingsPinnedHeaderBar(
            title: context.tr('settings.about', fallback: 'About'),
            onBack: () => _navigateBack(context),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.paddingOf(context).bottom + 32),
                  children: [
                    VowlBentoCard(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                      borderRadius: 16,
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: tokens.border),
                              color: tokens.bentoCompartment,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(17),
                              child: Image.asset(
                                iconAsset,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.auto_stories_rounded,
                                  size: 34,
                                  color: indigo,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Vowl',
                            softWrap: true,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr(
                              'about.tagline',
                              fallback: 'Focused vocabulary, voice practice, and daily mastery.',
                            ),
                            softWrap: true,
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: tokens.bentoCompartment,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: tokens.border),
                            ),
                            child: Text(
                              'v$_appVersion',
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SettingsSectionTitle(title: context.tr('about.app_info', fallback: 'App Info')),
                    SettingsGroup(
                      children: [
                        SettingsTile(
                          icon: Icons.groups_outlined,
                          title: context.tr('about.developer', fallback: 'Developer'),
                          trailingText: 'Vowl Team',
                          showChevron: false,
                        ),
                        SettingsTile(
                          icon: Icons.star_outline_rounded,
                          title: context.tr('settings.rate_vowl', fallback: 'Rate Vowl'),
                          onTap: () => SettingsActionsHelper.openRateStore(context),
                        ),
                        SettingsTile(
                          icon: Icons.mail_outline_rounded,
                          title: context.tr('about.contact_support', fallback: 'Contact Support'),
                          onTap: () => SettingsActionsHelper.openSupportEmail(context, appVersion: _appVersion),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SettingsSectionTitle(
                      title: context.tr('about.legal_licenses', fallback: 'Legal & Open Source'),
                    ),
                    SettingsGroup(
                      children: [
                        SettingsTile(
                          icon: Icons.privacy_tip_outlined,
                          title: context.tr('settings.privacy_policy', fallback: 'Privacy Policy'),
                          onTap: () => SettingsActionsHelper.openLegalUrl(context, isTerms: false),
                        ),
                        SettingsTile(
                          icon: Icons.description_outlined,
                          title: context.tr('settings.terms_of_service', fallback: 'Terms of Service'),
                          onTap: () => SettingsActionsHelper.openLegalUrl(context, isTerms: true),
                        ),
                        SettingsTile(
                          icon: Icons.code_rounded,
                          title: context.tr('about.licenses', fallback: 'Open-Source Licenses'),
                          onTap: () => showLicensePage(
                            context: context,
                            applicationName: 'Vowl',
                            applicationVersion: 'v$_appVersion',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
