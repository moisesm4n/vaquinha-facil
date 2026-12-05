plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.mmn_slt.vaquinha_facil"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.mmn_slt.vaquinha_facil"
        // Android 8.0 (SDD, seção 12).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "ambiente"
    productFlavors {
        create("dev") {
            dimension = "ambiente"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "Vaquinha (dev)"
        }
        create("prod") {
            dimension = "ambiente"
            manifestPlaceholders["appName"] = "Vaquinha Fácil"
        }
    }

    // Assinatura de produção pelas variáveis do release.yml (SDD 12).
    // Sem elas, o release local sai com a chave de debug.
    val keystore = System.getenv("VAQUINHA_KEYSTORE")
    signingConfigs {
        if (keystore != null) {
            create("producao") {
                storeFile = file(keystore)
                storePassword = System.getenv("VAQUINHA_KEYSTORE_SENHA")
                keyAlias = System.getenv("VAQUINHA_CHAVE_ALIAS")
                keyPassword = System.getenv("VAQUINHA_CHAVE_SENHA")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(
                if (keystore != null) "producao" else "debug",
            )
            isMinifyEnabled = true
            isShrinkResources = true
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
