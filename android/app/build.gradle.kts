import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Membaca google-services.json (Login Google / Firebase).
    id("com.google.gms.google-services")
}

// Signing release memakai keystore sendiri (android/key.properties).
// File key.properties + *.jks TIDAK di-commit (lihat .gitignore), simpan aman,
// karena update app di HP harus selalu pakai keystore yang sama.
// Kalau file belum ada, fallback ke debug signing supaya build tetap jalan.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.livora.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications memakai java.time, butuh desugaring
        // supaya tetap jalan di Android 7.0 (minSdk 24).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.livora.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Android menolak memasang APK yang versionCode-nya lebih kecil dari
        // yang sudah terpasang (dibaca sebagai turun versi, pesannya kadang
        // "paket tidak valid"). Build lama yang sempat terpasang di perangkat
        // dibuat dengan --split-per-abi, sehingga arm64-v8a mendapat offset
        // 2000 dan tercatat sebagai 2010. Karena itu nilai di sini harus di
        // atas 2010 supaya APK baru selalu terbaca sebagai pembaruan.
        versionCode = 2019
        versionName = flutter.versionName
    }

    // Hanya arm64-v8a. Dibuang di tahap packaging (bukan splits, karena
    // splits.abi bentrok dengan abiFilters yang disuntik Flutter Gradle
    // Plugin). packaging.jniLibs hanya membuang file .so arsitektur lain
    // tanpa menghapus library asli, jadi APK tetap utuh dan lebih kecil.
    packaging {
        jniLibs {
            excludes += setOf(
                "lib/armeabi-v7a/**",
                "lib/x86/**",
                "lib/x86_64/**",
                "lib/mips/**",
                "lib/mips64/**"
            )
        }
    }

    // Buang resource dan kode yang tidak dipakai supaya APK makin kecil.
    buildFeatures {
        buildConfig = true
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")

                // v1 (JAR signing) WAJIB ada karena minSdk 24 (Android 7.0).
                // Tanpa v1, APK ditolak sebagai "tidak valid" oleh sebagian
                // file manager, browser, dan installer di Android 7.x.
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            // Release penuh: signing keystore sendiri (bukan debug).
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }

            // Perkecil ukuran APK: hapus kode dan resource yang tidak terpakai.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
