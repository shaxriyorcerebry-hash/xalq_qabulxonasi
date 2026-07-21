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
// Ba'zi pluginlar eski `compileSdk` bilan keladi (flutter_pcm_sound — android-33),
// lekin ularning bog'liqliklari 34+ talab qiladi va build yiqiladi.
// Shuning uchun past bo'lganlarini majburlab ko'taramiz.
// AGP klasslari root skript classpath'ida yo'q — refleksiya orqali chaqiramiz.
fun Project.raiseCompileSdk() {
    val androidExt = extensions.findByName("android") ?: return
    val current = runCatching {
        androidExt.javaClass.getMethod("getCompileSdkVersion").invoke(androidExt) as? String
    }.getOrNull()
    val level = current?.removePrefix("android-")?.toIntOrNull() ?: return
    if (level >= 36) return
    runCatching {
        androidExt.javaClass
            .getMethod("compileSdkVersion", Int::class.javaPrimitiveType)
            .invoke(androidExt, 36)
    }
}

subprojects {
    // `evaluationDependsOn(":app")` ba'zi modullarni darhol baholaydi, shuning
    // uchun allaqachon baholanganlarga to'g'ridan-to'g'ri qo'llaymiz.
    if (state.executed) raiseCompileSdk() else afterEvaluate { raiseCompileSdk() }
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
