// 🔴 1. THIS BLOCK IS NEW (CONNECTS FIREBASE)
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // The Google Services Plugin
        classpath("com.google.gms:google-services:4.4.1")
    }
}

// ------------------------------------------------------
// 🟢 2. YOUR ORIGINAL CODE STARTS HERE
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}