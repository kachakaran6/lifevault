# Keep Flutter, SQLCipher, and Google Play Core classes intact for R8 release builds.
-keep class net.sqlcipher.** { *; }
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**
