# google_mlkit_text_recognition references the optional Chinese, Japanese,
# Korean and Devanagari recognizers. The app only bundles the Latin model,
# so tell R8 those classes are intentionally absent.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
