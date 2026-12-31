# Preserve file names and line numbers for readable release stack traces
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Keep Flutter, RevenueCat, and Google Mobile Ads reflection classes during R8 shrink
-keep class io.flutter.** { *; }
-keep class com.revenuecat.purchases.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.revenuecat.purchases.**
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
