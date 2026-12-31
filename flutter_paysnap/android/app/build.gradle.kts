import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.jxdigital.paysnap"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    val defaultTestAdmobAppId = "ca-app-pub-3940256099942544~3347511713"
    val dartDefineAdmobAppId = (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.mapNotNull { entry ->
            try {
                String(Base64.getDecoder().decode(entry), Charsets.UTF_8)
            } catch (_: IllegalArgumentException) {
                null
            }
        }
        ?.firstOrNull { it.startsWith("ADMOB_APP_ID=") }
        ?.substringAfter("ADMOB_APP_ID=")
        ?.takeIf { it.isNotBlank() }
    val admobAppId = (
        (project.findProperty("admobAppId") as String?)?.takeIf { it.isNotBlank() }
            ?: dartDefineAdmobAppId
            ?: System.getenv("ADMOB_APP_ID")?.takeIf { it.isNotBlank() }
            ?: defaultTestAdmobAppId
        ).trim()

    defaultConfig {
        applicationId = "com.jxdigital.paysnap"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            val isBundleTask = gradle.startParameter.taskNames.any {
                it.contains("bundle", ignoreCase = true)
            }
            val requireReleaseSigning = project.hasProperty("requireReleaseSigning")
            val allowTestAdmob = project.hasProperty("allowTestAdmobAppId")
            if (isBundleTask && admobAppId == defaultTestAdmobAppId && !allowTestAdmob) {
                throw GradleException(
                    "Refusing to build release app bundle with Google TEST AdMob App ID. Pass -PadmobAppId=<PROD_APP_ID> (or ADMOB_APP_ID env var)."
                )
            } else if (admobAppId == defaultTestAdmobAppId) {
                logger.warn(
                    "WARNING: Using Google TEST AdMob App ID (local QA only)."
                )
            }
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else if (isBundleTask || requireReleaseSigning) {
                throw GradleException(
                    "Missing android/key.properties. Refusing to sign a release app bundle with the debug key."
                )
            } else {
                logger.warn(
                    "WARNING: android/key.properties is missing — signing release APK with debug key (local QA only)."
                )
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}
