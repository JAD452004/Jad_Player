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
    project.afterEvaluate {
        if (project.name != "on_audio_query_android") return@afterEvaluate

        val androidExtension = project.extensions.findByName("android")
            ?: return@afterEvaluate
        val compileSdkSetter = androidExtension.javaClass.methods.firstOrNull {
            it.name == "setCompileSdkVersion" &&
                it.parameterTypes.singleOrNull() == Int::class.javaPrimitiveType
        } ?: error("Impossible de définir compileSdk pour on_audio_query_android.")

        compileSdkSetter.invoke(androidExtension, 36)
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
