plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle Plugin.
    // Kotlin sources are compiled by AGP 9 built-in Kotlin (default since AGP 9),
    // so no `org.jetbrains.kotlin.android` plugin is applied here.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.jeydolen.take_your_meds"

    compileSdk = flutter.compileSdkVersion

    defaultConfig {
        applicationId = "com.jeydolen.take_your_meds"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        // Required to compile against SDK 37 with AGP 9.
        sourceCompatibility = JavaVersion.VERSION_25
        targetCompatibility = JavaVersion.VERSION_25
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring(libs.desugar.jdk.libs)
}

kotlin {
    compilerOptions {
        jvmTarget.set(
            org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_25
        )
    }
}