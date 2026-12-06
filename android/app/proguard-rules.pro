-keep class androidx.glance.** { *; }
-keep class io.devopen.subzilla.widget.** { *; }
-keepclassmembers class * extends androidx.glance.appwidget.GlanceAppWidget { *; }
-keepclassmembers class * extends androidx.glance.appwidget.GlanceAppWidgetReceiver { *; }

# Keep R8 behaviour from before AGP 9 (proguard-android.txt had -dontoptimize).
# Remove after testing an optimized release build.
-dontoptimize
