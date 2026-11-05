# ML Kit text recognition references optional language packs (Chinese,
# Devanagari, Japanese, Korean) that TimeTab does not bundle; only Latin is
# used. Without these, R8 fails release builds with "Missing class" errors.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit discovers its components by reflection. If R8 renames or strips
# them, text recognition crashes in release builds with a
# NullPointerException even though debug builds work.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
