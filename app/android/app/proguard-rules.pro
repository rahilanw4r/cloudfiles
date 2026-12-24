# Google ML Kit's Flutter plugin mentions every optional script options class,
# while CloudFiles bundles only the Latin recognition model. Suppress R8 missing
# class warnings for the unused Chinese, Devanagari, Japanese, and Korean
# option classes.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions

# CRITICAL: Preserve FlutterEngine and GeneratedPluginRegistrant signatures!
# Without keeping FlutterEngine, AGP 9 / R8 obfuscates FlutterEngine to a short
# name (e.g. Lvz;), which breaks Flutter's reflective lookup:
#   GeneratedPluginRegistrant.class.getDeclaredMethod("registerWith", FlutterEngine.class)
# causing ALL Flutter plugins (path_provider, flutter_secure_storage, sqlcipher,
# file_picker, etc.) to silently fail to register in release builds.
-keep class io.flutter.embedding.engine.FlutterEngine { *; }
-keep class io.flutter.embedding.engine.plugins.** { *; }
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }

# Keep Android plugin classes and reflection-loaded crypto/storage libraries.
-keep class com.bootscreen.cloudfiles.** { *; }
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class dev.fluttercommunity.** { *; }
-keep class com.pravera.flutter_foreground_task.** { *; }
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class eu.simonbinder.sqlite3_flutter_libs.** { *; }
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
