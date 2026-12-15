import java.io.FileInputStream
import java.util.Base64
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin
    // (Kotlin is built in: android.builtInKotlin=true).
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

val releaseStoreFilePath = keystoreProperties.getProperty("storeFile")?.trim().orEmpty()
val releaseStorePassword = keystoreProperties.getProperty("storePassword")?.trim().orEmpty()
val releaseKeyAlias = keystoreProperties.getProperty("keyAlias")?.trim().orEmpty()
val releaseKeyPassword = keystoreProperties.getProperty("keyPassword")?.trim().orEmpty()
val hasReleaseSigning =
    keystorePropertiesFile.exists() &&
    releaseStoreFilePath.isNotEmpty() &&
    releaseStorePassword.isNotEmpty() &&
    releaseKeyAlias.isNotEmpty() &&
    releaseKeyPassword.isNotEmpty() &&
    rootProject.file(releaseStoreFilePath).exists()

android {
    namespace = "com.brijesh.stitchflow"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.brijesh.stitchflow"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        resValue("string", "app_name", "StitchFlow")
    }

    buildFeatures {
        resValues = true
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = rootProject.file(releaseStoreFilePath)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // Fail safely on release tasks instead of silently shipping a debug-signed
                // release artifact. Allow local QA APK builds only when -PallowDebugSigning=true
                // or --dart-define=ALLOW_DEBUG_SIGNING=true is explicitly passed (never for AAB).
                val dartDefines = mutableMapOf<String, String>()
                if (project.hasProperty("dart-defines")) {
                    project.property("dart-defines").toString().split(",").forEach { entry ->
                        val decoded = String(
                            Base64.getDecoder().decode(entry),
                            Charsets.UTF_8
                        )
                        val parts = decoded.split("=", limit = 2)
                        if (parts.size == 2) dartDefines[parts[0]] = parts[1]
                    }
                }
                val allowDebugSigning =
                    (project.findProperty("allowDebugSigning")?.toString()?.toBoolean() == true) ||
                    (dartDefines["ALLOW_DEBUG_SIGNING"]?.toBoolean() == true)
                val taskNames = gradle.startParameter.taskNames.map { it.lowercase() }
                val releaseTasks = taskNames.filter { it.contains("release") }
                val isBundleTask = taskNames.any { it.contains("bundle") }
                if (releaseTasks.isNotEmpty() && allowDebugSigning && !isBundleTask) {
                    logger.warn(
                        "WARNING: android/key.properties not found. Signing release APK " +
                            "(com.brijesh.stitchflow) with debug keystore for local QA only."
                    )
                    signingConfig = signingConfigs.getByName("debug")
                } else if (releaseTasks.isNotEmpty()) {
                    throw GradleException(
                        "Missing or incomplete Android release signing config. " +
                            "Create android/key.properties (see android/key.properties.example) " +
                            "pointing to your local upload keystore before building a release artifact, " +
                            "or pass -PallowDebugSigning=true for local QA APK builds."
                    )
                }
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
