## Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

## SQLite
-keep class org.sqlite.** { *; }
-keep class org.sqlite.database.** { *; }

## Notifications
-keep class com.dexterous.** { *; }

## Gson (used by flutter_local_notifications)
-keep class com.google.gson.** { *; }
-keepattributes *Annotation*

## Play Core (deferred components)
-dontwarn com.google.android.play.core.**
