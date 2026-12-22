pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

// AGP and Kotlin are pinned with literal versions here because settings scripts
// run before the version-catalog accessors (`libs.…`) are available. Library
// dependencies use the catalog in gradle/libs.versions.toml instead.
plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.5.3" apply false
    // Classpath entry only: AGP 9 compiles Kotlin through its built-in Kotlin,
    // which is on by default, so modules do not apply this plugin explicitly.
    id("org.jetbrains.kotlin.android") version "2.5.0" apply false
}

include(":app")