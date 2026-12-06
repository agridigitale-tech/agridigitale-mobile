# Flutter Rules
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Flutter Plugins
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.plugins.**

# OneSignal
-keep class com.onesignal.** { *; }
-dontwarn com.onesignal.**

# Sqflite
-keep class com.tekartik.sqflite.** { *; }

# Audio & Media
-keep class xyz.luan.audioplayers.** { *; }

# App Package
-keep class com.agridigitale.app.** { *; }

# Strip line numbers and source file names in release for anti-reverse engineering
-renamesourcefileattribute SourceFile
-keepattributes SourceFile,LineNumberTable
-repackageclasses ''
-allowaccessmodification

# Supprimer les logs en release
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
    public static int w(...);
}
