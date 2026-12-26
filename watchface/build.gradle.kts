import java.util.Properties

plugins {
    id("com.android.application")
}

// La misma clave de subida que la aplicación; sin ella, la de pruebas.
val keyFile = file("../android/key.properties")
val keys = Properties().apply { if (keyFile.exists()) keyFile.inputStream().use { load(it) } }

android {
    namespace = "io.github.nesherben.cala.watchface"
    compileSdk = 36

    defaultConfig {
        applicationId = "io.github.nesherben.cala.watchface"
        // El tiempo del reloj llegó con la versión 2 del formato: Wear OS 5.
        minSdk = 34
        targetSdk = 36
        versionCode = 10
        versionName = "1.4.3"
    }

    // Solo recursos: el formato no admite código.
    enableKotlin = false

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

    lint {
        // Las imágenes las nombra watchface.xml, que el analizador no lee.
        disable += "UnusedResources"
        // `local.properties` es de cada equipo y no se guarda en git.
        disable += "PropertyEscape"
    }

    buildTypes {
        release {
            // Quita las clases vacías. Los recursos se quedan todos: el XML los
            // nombra y el compilador no lo ve.
            isMinifyEnabled = true
            isShrinkResources = false
            // Para GitHub, `-Pgithub`: la clave con la que se instaló desde allí, o no se
            // podría actualizar encima.
            val upload = keyFile.exists() && !project.hasProperty("github")
            signingConfig = signingConfigs.getByName(if (upload) "upload" else "debug")
        }
    }
}

// Mejor fallar aquí que descubrirlo al subirlo a Play.
gradle.taskGraph.whenReady {
    if (!keyFile.exists() && allTasks.any { it.name == "bundleRelease" }) {
        throw GradleException("Falta android/key.properties: ver docs/DESARROLLO.md")
    }
}
