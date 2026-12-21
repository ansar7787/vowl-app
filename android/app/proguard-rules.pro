# ─── Flutter Embedding ───────────────────────────────────────────
# Rely on Flutter SDK's flutter_proguard_rules.pro + @Keep annotations so R8
# can shrink, optimize, and obfuscate Flutter plugin/platform classes.
-keep class io.flutter.app.FlutterApplication { *; }

# ─── Firebase & Google Play Services ─────────────────────────────
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**
-dontwarn com.google.ads.**

# ─── Firebase Crashlytics ────────────────────────────────────────
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# ─── Razorpay ────────────────────────────────────────────────────
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keepattributes JavascriptInterface
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** { *; }
-keep class proguard.annotation.Keep
-keep class proguard.annotation.KeepClassMembers
-keepclassmembers class * {
    @proguard.annotation.Keep *;
}

# ─── General Reflection & Desugaring ─────────────────────────────
-keepattributes Signature
-keep class sun.misc.Unsafe { *; }
-dontwarn java.nio.file.*
-dontwarn org.codehaus.mojo.animal_sniffer.IgnoreJRERequirement

# ─── Google Play Core & ML Kit ───────────────────────────────────
-dontwarn com.google.android.play.core.**
-dontwarn com.google.mlkit.**

# ─── Flutter Local Notifications ─────────────────────────────────
# Receivers and Gson models already carry @Keep; preserve ActionBroadcastReceiver too
-keep class com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver { *; }
