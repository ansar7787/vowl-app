package com.vowl.app

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val EMAIL_CHANNEL = "com.vowl.app/email_launcher"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EMAIL_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "openEmailInbox") {
                    try {
                        // 1. Primary: open default email application directly to its Main / Inbox dashboard
                        val emailAppIntent = Intent(Intent.ACTION_MAIN).apply {
                            addCategory(Intent.CATEGORY_APP_EMAIL)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        if (emailAppIntent.resolveActivity(packageManager) != null) {
                            startActivity(emailAppIntent)
                            result.success(true)
                            return@setMethodCallHandler
                        }

                        // 2. Secondary fallback: generic mail view intent
                        val mailtoIntent = Intent(Intent.ACTION_VIEW, Uri.parse("mailto:")).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        if (mailtoIntent.resolveActivity(packageManager) != null) {
                            startActivity(mailtoIntent)
                            result.success(true)
                            return@setMethodCallHandler
                        }

                        result.success(false)
                    } catch (e: ActivityNotFoundException) {
                        result.success(false)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // Read ThemeCubit's persisted mode before super.onCreate to configure edge-to-edge bar contrast and prevent flicker
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val persistedMode = prefs.getString("flutter.vowl_theme_mode", null)
        val isMidnight = prefs.getBoolean("flutter.vowl_is_midnight", false)
        val isSystemDark = (resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) == android.content.res.Configuration.UI_MODE_NIGHT_YES
        val useDarkTheme = when (persistedMode) {
            "dark" -> true
            "light" -> false
            else -> prefs.getBoolean("flutter.dark_mode", false) ||
                (isSystemDark && !prefs.contains("flutter.dark_mode"))
        }

        // Lock portrait orientation on standard mobile phones (width < 600dp);
        // allow adaptive layout on tablets and foldables (Android 16 large-screen compliant)
        val isTablet = resources.configuration.smallestScreenWidthDp >= 600
        if (!isTablet) {
            requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        }

        // Request highest available display refresh rate (e.g. 90Hz/120Hz/144Hz)
        // Guarantees maximum hardware smoothness across all phone brands (Samsung, OnePlus, Motorola, Xiaomi, POCO)
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
            try {
                val currentDisplay = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R) {
                    display
                } else {
                    @Suppress("DEPRECATION")
                    windowManager.defaultDisplay
                }
                val modes = currentDisplay?.supportedModes
                if (!modes.isNullOrEmpty()) {
                    var bestMode = modes[0]
                    for (mode in modes) {
                        if (mode.refreshRate > bestMode.refreshRate) {
                            bestMode = mode
                        }
                    }
                    if (bestMode.refreshRate > 60f) {
                        val params = window.attributes
                        params.preferredDisplayModeId = bestMode.modeId
                        window.attributes = params
                    }
                }
            } catch (_: Exception) {}
        }

        val initialBgColor = when {
            useDarkTheme && isMidnight -> Color.BLACK
            useDarkTheme -> Color.parseColor("#020617")
            else -> Color.WHITE
        }
        window.decorView.setBackgroundColor(initialBgColor)

        super.onCreate(savedInstanceState)

        // Apply AFTER super.onCreate because FlutterFragmentActivity.onCreate() invokes
        // configureStatusBarForFullscreenFlutterExperience(), which resets statusBarColor
        // to 0x40000000 (translucent dark scrim) on Android <= 14.
        // On Android 15+ (API 35+), edge-to-edge is system-enforced; configure insets and
        // contrast directly so androidx.activity's EdgeToEdgeApi35 does not invoke the
        // deprecated Window.setStatusBarColor/setNavigationBarColor(0) setters.
        if (Build.VERSION.SDK_INT >= 35) {
            WindowCompat.setDecorFitsSystemWindows(window, false)
            window.isNavigationBarContrastEnforced = false
            WindowInsetsControllerCompat(window, window.decorView).apply {
                isAppearanceLightStatusBars = !useDarkTheme
                isAppearanceLightNavigationBars = !useDarkTheme
            }
        } else {
            val transparentBarStyle = if (useDarkTheme) {
                SystemBarStyle.dark(Color.TRANSPARENT)
            } else {
                SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT)
            }
            enableEdgeToEdge(
                statusBarStyle = transparentBarStyle,
                navigationBarStyle = transparentBarStyle,
            )
        }
        window.decorView.setBackgroundColor(initialBgColor)
    }
}
