plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "id.pavingjoss.shop"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "id.pavingjoss.shop"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val releaseStore = providers.environmentVariable("SHOP_ANDROID_KEYSTORE").orNull
    val releaseKeys = listOf(
        providers.environmentVariable("SHOP_ANDROID_STORE_PASSWORD").orNull,
        providers.environmentVariable("SHOP_ANDROID_KEY_ALIAS").orNull,
        providers.environmentVariable("SHOP_ANDROID_KEY_PASSWORD").orNull,
    )
    if (!releaseStore.isNullOrBlank() && releaseKeys.all { !it.isNullOrBlank() }) {
        val distribution = signingConfigs.create("distribution") {
            storeFile = file(releaseStore)
            storePassword = releaseKeys[0]
            keyAlias = releaseKeys[1]
            keyPassword = releaseKeys[2]
        }
        buildTypes.getByName("release").signingConfig = distribution
    }

    // Unit and debug builds do not require access to distribution credentials.
    val verifyReleaseSigning = tasks.register("verifyReleaseSigning") {
        doLast {
            check(!releaseStore.isNullOrBlank() &&
                file(releaseStore).isFile &&
                releaseKeys.all { !it.isNullOrBlank() }) {
                "Configure the SHOP_ANDROID_* distribution signing variables before building release."
            }
        }
    }
    tasks.matching { it.name == "preReleaseBuild" }.configureEach {
        dependsOn(verifyReleaseSigning)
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
    implementation("androidx.credentials:credentials:1.5.0")
    implementation("androidx.credentials:credentials-play-services-auth:1.5.0")
    implementation("com.google.android.libraries.identity.googleid:googleid:1.1.1")
}
