allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Force all Android library plugin subprojects (e.g. printing) to compile
// against SDK 36.  plugins.withId() fires when the plugin is applied, which
// is before evaluation completes — avoids the "already evaluated" error.
subprojects {
    plugins.withId("com.android.library") {
        (extensions.findByName("android")
                as? com.android.build.gradle.LibraryExtension)
            ?.compileSdk = 36
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
