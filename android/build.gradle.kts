import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Preserve Flutter plugin evaluation order.
subprojects {
    if (project.name != "app") {
        try {
            project.evaluationDependsOn(":app")
        } catch (_: Exception) {
            // Ignore if already evaluated or evaluation is in progress.
        }
    }
}

// Use Java 17 compatibility for Kotlin compilation.
subprojects {
    tasks.withType<KotlinCompile>().configureEach {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
    }
}

// Clean build directory.
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}