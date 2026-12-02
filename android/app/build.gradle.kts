import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val uploadKeyProperties = Properties()
val uploadKeyPropertiesFile = rootProject.file("key.properties")
if (uploadKeyPropertiesFile.exists()) {
    uploadKeyPropertiesFile.inputStream().use { input ->
        uploadKeyProperties.load(input)
    }
}
val uploadKeyStorePath = uploadKeyProperties.getProperty("storeFile")?.trim().orEmpty()
val uploadKeyStore = uploadKeyStorePath.takeIf { it.isNotEmpty() }?.let { file(it) }
val hasUploadSigningConfig = uploadKeyStorePropertiesAreComplete(
    uploadKeyProperties,
    uploadKeyStore,
)

android {
    namespace = "kz.stolik.booking"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "kz.stolik.booking"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (hasUploadSigningConfig) {
        signingConfigs {
            create("release") {
                storeFile = uploadKeyStore
                storePassword = requireNotNull(
                    uploadKeyProperties.getProperty("storePassword"),
                )
                keyAlias = requireNotNull(
                    uploadKeyProperties.getProperty("keyAlias"),
                )
                keyPassword = requireNotNull(
                    uploadKeyProperties.getProperty("keyPassword"),
                )
            }
        }
    }

    buildTypes {
        release {
            if (hasUploadSigningConfig) {
                signingConfig = signingConfigs.getByName("release")
            } else if (gradle.startParameter.taskNames.any {
                    it.contains("release", ignoreCase = true)
                }) {
                throw GradleException(
                    "Release builds require a complete android/key.properties and its upload keystore. " +
                        "See android/key.properties.example.",
                )
            }
        }
    }
}

flutter {
    source = "../.."
}

fun uploadKeyStorePropertiesAreComplete(
    properties: Properties,
    keyStore: File?,
): Boolean = keyStore?.isFile == true &&
    listOf("storePassword", "keyAlias", "keyPassword").all {
        !properties.getProperty(it).isNullOrBlank()
    }
