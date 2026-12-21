import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/app_update_dialog.dart';
import 'package:vowl/core/utils/app_lifecycle_handler.dart';
import 'package:vowl/core/utils/app_update_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/home/presentation/widgets/vowl_bottom_nav_bar.dart';

/// Root application scaffold wrapping top-level tab destinations in a stateful shell.
class MainWrapper extends StatefulWidget {
  /// Navigation shell governing indexed stack tab routing.
  final StatefulNavigationShell navigationShell;

  /// Creates a [MainWrapper] with [navigationShell].
  const MainWrapper({required this.navigationShell, super.key});

  @visibleForTesting
  static void resetSessionCheck() {
    _MainWrapperState._hasCheckedForUpdateThisSession = false;
    _MainWrapperState._lastUpdateCheckTime = null;
  }

  @override
  State<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends State<MainWrapper> {
  static bool _hasCheckedForUpdateThisSession = false;
  static DateTime? _lastUpdateCheckTime;
  bool _isCheckingUpdate = false;
  AppLifecycleListener? _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleHandler.createListener(
      onResume: _onAppResumed,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    super.dispose();
  }

  void _onAppResumed() {
    // Re-evaluate if a forced update is still required (e.g. user pressed Back
    // from Play Store without updating), or if >1 hour elapsed since last check.
    final lastCheck = _lastUpdateCheckTime;
    final stale = lastCheck == null ||
        DateTime.now().difference(lastCheck) >= const Duration(hours: 1);
    if (stale && !AppUpdateDialog.isShowing) {
      unawaited(_checkUpdate(isResume: true));
    }
  }

  Future<void> _checkUpdate({bool isResume = false}) async {
    if (_isCheckingUpdate || !mounted) return;
    if (!isResume && _hasCheckedForUpdateThisSession) return;
    if (!di.sl.isRegistered<AppUpdateService>()) return;

    _isCheckingUpdate = true;
    try {
      final updateService = di.sl<AppUpdateService>();
      final updateInfo = await updateService.checkForUpdate();

      // Only lock out future session checks once remote data was actually fresh
      // (or a real update was found), so offline startup recovers when online.
      if (updateInfo.isRemoteDataFresh || updateInfo.hasUpdate) {
        _hasCheckedForUpdateThisSession = true;
        _lastUpdateCheckTime = DateTime.now();
      }

      if (updateInfo.hasUpdate && mounted && !AppUpdateDialog.isShowing) {
        await AppUpdateDialog.show(context, updateInfo: updateInfo);
      }
    } finally {
      _isCheckingUpdate = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.navigationShell.currentIndex != 0) {
          widget.navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        extendBody: false,
        resizeToAvoidBottomInset: false,
        body: widget.navigationShell,
        bottomNavigationBar: VowlBottomNavBar(
          navigationShell: widget.navigationShell,
        ),
      ),
    );
  }
}
