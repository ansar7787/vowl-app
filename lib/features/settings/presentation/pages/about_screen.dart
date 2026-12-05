import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/review_service.dart';

/// Informational screen presenting application version details, legal terms,
/// privacy policies, and developer contact channels.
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
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _appVersion = info.version;
    });
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.slate900 : AppColors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          const MeshGradientBackground(),
          CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              _buildAppBar(context, isDark),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    40.h,
                    AppSpacing.screen,
                    MediaQuery.of(context).padding.bottom + 32.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 96.r,
                        height: 96.r,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24.r),
                          boxShadow: [
                            BoxShadow(
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.35)
                                  : AppColors.indigo500.withValues(alpha: 0.2),
                              blurRadius: 18.r,
                              offset: Offset(0, 6.h),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24.r),
                          child: Image.asset(
                            isDark
                                ? 'assets/images/appstore/app_store_dark.png'
                                : 'assets/images/appstore/app_store_light.png',
                            fit: BoxFit.contain,
                            semanticLabel: 'Vowl Logo',
                          ),
                        ),
                      ),
                      SizedBox(height: 24.h),
                      Text(
                        'Vowl',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 32.sp,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'English Language Learning App',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 16.sp,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'Version $_appVersion',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          color: isDark ? Colors.white54 : Colors.black38,
                        ),
                      ),
                      SizedBox(height: 40.h),
                      _buildInfoTile(
                        context,
                        title: 'Developer',
                        subtitle: 'Vowl Team',
                        icon: Icons.person_rounded,
                        isDark: isDark,
                      ),
                      SizedBox(height: 16.h),
                      _buildInfoTile(
                        context,
                        title: 'Contact',
                        subtitle: 'support.vowl.app@gmail.com',
                        icon: Icons.email_rounded,
                        isDark: isDark,
                        onTap: () =>
                            _launchUrl('mailto:support.vowl.app@gmail.com'),
                      ),
                      SizedBox(height: 40.h),
                      _buildActionBtn(
                        context,
                        title: 'View Open Source Licenses',
                        icon: Icons.assignment_rounded,
                        isDark: isDark,
                        onTap: () {
                          showLicensePage(
                            context: context,
                            applicationName: 'Vowl',
                            applicationVersion: _appVersion,
                            applicationIcon: Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.h),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12.r),
                                child: Image.asset(
                                  isDark
                                      ? 'assets/images/appstore/app_store_dark.png'
                                      : 'assets/images/appstore/app_store_light.png',
                                  width: 48.r,
                                  height: 48.r,
                                  fit: BoxFit.contain,
                                  semanticLabel: 'Vowl Logo',
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 16.h),
                      _buildActionBtn(
                        context,
                        title: 'Privacy Policy',
                        icon: Icons.policy_rounded,
                        isDark: isDark,
                        onTap: () => _launchUrl(
                          AppUrls.privacyPolicy,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      _buildActionBtn(
                        context,
                        title: 'Terms of Service',
                        icon: Icons.description_rounded,
                        isDark: isDark,
                        onTap: () => _launchUrl(
                          AppUrls.termsOfService,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      _buildActionBtn(
                        context,
                        title: context.tr(
                          'settings.rate_app',
                          fallback: 'Rate Vowl',
                        ),
                        icon: Icons.star_rounded,
                        isDark: isDark,
                        onTap: () async {
                          if (di.sl.isRegistered<ReviewService>()) {
                            await di.sl<ReviewService>().openStoreListing();
                          } else {
                            await _launchUrl(AppUrls.playStoreWebUrl);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isDark) {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      centerTitle: true,
      flexibleSpace: Container(
        color: (isDark ? AppColors.slate900 : AppColors.white).withValues(
          alpha: 0.94,
        ),
      ),
      leading: IconButton(
        icon: Container(
          padding: EdgeInsets.all(8.r),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
              ),
            ],
          ),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 16.r,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        onPressed: () => context.canPop()
            ? context.pop()
            : context.go(AppRouter.settingsRoute),
      ),
      title: Text(
        context.tr('settings.about', fallback: 'About'),
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 22.sp,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildInfoTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isDark,
    VoidCallback? onTap,
  }) {
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final cardBorder = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.card,
          vertical: 12.h,
        ),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: cardBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: AppColors.indigo500.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.indigo500, size: 20.w),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBtn(
    BuildContext context, {
    required String title,
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final cardBorder = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.card,
          vertical: 16.h,
        ),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: cardBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.slate500, size: 22.w),
            SizedBox(width: 16.w),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? Colors.white54 : Colors.black38,
              size: 24.w,
            ),
          ],
        ),
      ),
    );
  }
}
