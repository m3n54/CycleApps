# Flutter wrapper & plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# OTA Update FileProvider
-keep class sk.fourq.otaupdate.** { *; }

# Firebase / Firestore / Play Core
-dontwarn com.google.android.play.core.**
-keepattributes Signature,InnerClasses,EnclosingMethod
