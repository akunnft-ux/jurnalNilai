import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signing release: baca android/key.properties bila ada (diisi GitHub Actions dari secrets).
// Bila tidak ada (build lokal / secrets belum diisi), pakai konfigurasi debug (PRD bagian 11).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val pakaiKeystore = keystorePropertiesFile.exists()
if (pakaiKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

dependencies {
    // FileProvider untuk membuka APK hasil unduhan pembaruan lewat installer sistem.
    implementation("androidx.core:core-ktx:1.13.1")
}

android {
    namespace = "id.nilaisiswa.nilai_siswa"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "id.nilaisiswa.nilai_siswa"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (pakaiKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (pakaiKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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
