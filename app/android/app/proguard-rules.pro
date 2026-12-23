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

# Preserve Flutter plugin registrant, path_provider, and secure storage classes
# under AGP 9 / R8 full-mode shrinking in release builds.
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.util.PathUtils { *; }
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.bootscreen.cloudfiles.** { *; }
