import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Clave de subida a Google Play. El archivo no se guarda en git; sin él, la
// versión final se firma con la de pruebas y Play la rechaza.
val keyFile = rootProject.file("key.properties")
val keys = Properties().apply { if (keyFile.exists()) keyFile.inputStream().use { load(it) } }

android {
    namespace = "io.github.nesherben.cala"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.nesherben.cala"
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

    signingConfigs {
        if (keyFile.exists()) {
            create("upload") {
                storeFile = file(keys.getProperty("storeFile"))
                storePassword = keys.getProperty("storePassword")
                keyAlias = keys.getProperty("keyAlias")
                keyPassword = keys.getProperty("keyPassword")
            }
        }
    }

    androidResources {
        // Las bibliotecas traen muchos más. Con ellos, un móvil en catalán y después
        // en español tendría el widget en inglés.
        localeFilters += listOf("en", "es")
    }

    lint {
        // Lo pide una clase de geolocator para ubicarse en segundo plano, que Cala no usa.
        disable += "NotificationPermission"
        // `local.properties` lo escribe Flutter en cada equipo y no se guarda en git.
        disable += "PropertyEscape"
    }

    // Dos versiones del mismo código. La de GitHub se actualiza sola; la de Play no puede:
    // allí lo hace la tienda.
    flavorDimensions += "store"
    productFlavors {
        create("github") {
            dimension = "store"
            // No cambiar: con otra firma no se podría instalar encima de las publicadas.
            signingConfig = signingConfigs.getByName("debug")
        }
        create("play") {
            dimension = "store"
            signingConfig = signingConfigs.getByName(if (keyFile.exists()) "upload" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // FileProvider. Es la versión que ya traen los demás paquetes.
    implementation("androidx.core:core:1.18.0")
    // Permiso de Google para la copia en Drive. La versión de GitHub no lo lleva.
    "playImplementation"("com.google.android.gms:play-services-auth:21.6.0")
}

// Mejor fallar aquí que descubrirlo al subirlo a Play.
gradle.taskGraph.whenReady {
    if (allTasks.any { it.name == "bundleGithubRelease" }) {
        throw GradleException("El paquete para Play se genera con --flavor play")
    }
    if (!keyFile.exists() && allTasks.any { it.name == "bundlePlayRelease" }) {
        throw GradleException("Falta android/key.properties: ver docs/DESARROLLO.md")
    }
}

flutter {
    source = "../.."
}
