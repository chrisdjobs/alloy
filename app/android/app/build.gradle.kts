import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing material is NEVER committed (see android/.gitignore). It is
// supplied at build time via either:
//   * environment variables (ALLOY_KEYSTORE_PATH, ALLOY_KEYSTORE_PASSWORD,
//     ALLOY_KEY_ALIAS, ALLOY_KEY_PASSWORD), used by CI, or
//   * a git-ignored android/key.properties file, for local release builds.
// Environment variables take precedence over key.properties. If no complete
// signing config is found, the release build is left UNSIGNED: F-Droid expects
// an unsigned release APK so it can sign the artifact with its own key.
// An unsigned build must never be distributed as a real release.
val keyProps = Properties()
rootProject.file("key.properties").takeIf { it.exists() }
    ?.inputStream()?.use { keyProps.load(it) }

fun signingValue(envKey: String, propKey: String): String? =
    System.getenv(envKey)?.takeIf { it.isNotEmpty() } ?: keyProps.getProperty(propKey)

val releaseStorePath = signingValue("ALLOY_KEYSTORE_PATH", "storeFile")
val releaseStorePassword = signingValue("ALLOY_KEYSTORE_PASSWORD", "storePassword")
val releaseKeyAlias = signingValue("ALLOY_KEY_ALIAS", "keyAlias")
val releaseKeyPassword = signingValue("ALLOY_KEY_PASSWORD", "keyPassword")

val hasReleaseSigning = releaseStorePath != null &&
    file(releaseStorePath).exists() &&
    releaseStorePassword != null &&
    releaseKeyAlias != null &&
    releaseKeyPassword != null

if (hasReleaseSigning) {
    logger.lifecycle("Alloy: release build will be signed with the configured release keystore.")
} else {
    logger.lifecycle("Alloy: no release signing config found; release build will be UNSIGNED (e.g. for F-Droid, which signs it itself).")
}

android {
    namespace = "com.dynamjobs.alloy"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // F-Droid's `check apk` step rejects APKs that carry extra APK Signing Block
    // entries. AGP embeds a compressed dependency list ("Dependency metadata")
    // by default, so it is disabled here for both APK and AAB outputs.
    // This has no runtime effect.
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    defaultConfig {
        applicationId = "com.dynamjobs.alloy"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Both come from pubspec.yaml (`version: <name>+<code>`).
        // With --split-per-abi the Flutter Gradle Plugin automatically makes the
        // versionCode unique per ABI (abi * 1000 + versionCode, with
        // abi = 1/2/4 for armeabi-v7a/arm64-v8a/x86_64).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(releaseStorePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // Use the real release signing config only when complete signing
            // material is available. Otherwise the release stays UNSIGNED,
            // which is what F-Droid expects.
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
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