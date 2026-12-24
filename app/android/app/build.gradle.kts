import com.android.build.api.variant.FilterConfiguration
import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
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
        // flutter_local_notifications needs the Java 8+ time APIs desugared on
        // older Android versions, even when only showing a notification.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
    }

    // F-Droid's `check apk` step rejects APKs that carry extra APK Signing Block
    // entries. AGP embeds a compressed dependency list ("Dependency metadata")
    // by default, so it is disabled here for both APK and AAB outputs.
    // This has no runtime effect.
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    packaging {
        jniLibs {
            // youtubedl-android extracts its Python runtime from a bundled
            // `libpython.zip.so` next to the other native libraries, so the
            // libraries must exist as files in the install directory instead
            // of being loaded straight from the APK.
            useLegacyPackaging = true
        }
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
        // abi = 1/2/4 for armeabi-v7a/arm64-v8a/x86_64). Alloy replaces that
        // scheme with its own one; see the androidComponents callback below.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "dist"

    // Two distribution channels, same applicationId: a device can install one
    // or the other, never both. Both inherit the applicationId from
    // defaultConfig on purpose.
    productFlavors {
        // Build distributed from alloy's own website. It is the only channel
        // that will carry the in-app updater: the release workflow builds it
        // with --dart-define=UPDATER_ENABLED=true.
        create("web") {
            dimension = "dist"
        }
        // F-Droid and Google Play build. It must never carry the in-app
        // updater: those stores deliver updates signed with their own key, and
        // an APK signed by a different key cannot upgrade this one.
        create("store") {
            dimension = "dist"
        }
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

// Version code of every APK: 10 * base + ABI digit, where base is the number
// after `+` in pubspec.yaml (flutter.versionCode) and the ABI digit is
// armeabi-v7a 1, arm64-v8a 2, x86_64 3. Version 1.0.1+7 therefore ships as
// 71, 72 and 73, which keeps each ABI on its own increasing line.
//
// The Flutter Gradle Plugin also rewrites the version code of every
// --split-per-abi output, to ABI_VERSION * 1000 + base (1/2/4). Its callback
// is registered when the plugin is applied, and androidComponents callbacks
// run in registration order, so this one runs later and the value set here
// wins.
//
// Keep this at the top level of the script, never inside afterEvaluate: AGP
// finalizes VariantOutput.versionCode at the end of configuration and a later
// write fails with "The value for this property cannot be changed any
// further". The legacy `android.applicationVariants` /
// `output.versionCodeOverride` pair from older AGP versions does not compile
// against the AGP this project builds with (9.x).
val abiVersionCodes = mapOf(
    "armeabi-v7a" to 1,
    "arm64-v8a" to 2,
    "x86_64" to 3,
)

androidComponents {
    onVariants { variant ->
        variant.outputs.forEach { output ->
            val abi = output.filters
                .firstOrNull { it.filterType == FilterConfiguration.FilterType.ABI }
                ?.identifier
            val abiCode = abiVersionCodes[abi] ?: return@forEach
            output.versionCode.set(flutter.versionCode * 10 + abiCode)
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

dependencies {
    // desugar_jdk_libs provides the java.time APIs that
    // flutter_local_notifications uses on old Android versions.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // FileProvider for the web-only updater: the downloaded APK reaches the
    // system installer as a content URI, which needs androidx.core.
    implementation("androidx.core:core-ktx:1.16.0")
    // Android home-screen widget: Glance's declarative Compose API for
    // AppWidgets. 1.2.0 is the latest stable line compatible with AGP 9.1.
    implementation("androidx.glance:glance:1.2.0")
    implementation("androidx.glance:glance-appwidget:1.2.0")
    // yt-dlp on device for YouTube Music: bundled Python runtime plus a
    // runtime-updatable yt-dlp. Only the library module is used; the FFmpeg
    // module is not needed because downloads keep the native M4A stream.
    implementation("io.github.junkfood02.youtubedl-android:library:0.18.1")
}