// Esfera de Cala para Wear OS. Va aparte de la aplicación: Google Play no deja
// mezclarlas en el mismo paquete.
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("com.android.application") version "9.1.0" apply false
}

dependencyResolutionManagement {
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "watchface"
