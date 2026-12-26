import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The values passed with --dart-define, for the manifest to use the same ones as the Dart code.
val dartDefines = (findProperty("dart-defines") as String?)
    .orEmpty()
    .split(",")
    .filter(String::isNotEmpty)
    .associate { encoded ->
        val define = String(Base64.getDecoder().decode(encoded))
        define.substringBefore("=") to define.substringAfter("=")
    }

android {
    namespace = "dev.telegram_native_login_example"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.telegram_native_login_example"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["telegramLoginHost"] =
            dartDefines["TELEGRAM_ANDROID_LOGIN_HOST"] ?: "app123456-login.tg.dev"
    }

    buildTypes {
        release {
            // The debug keys are enough for an example, and let `flutter run --release` work.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
