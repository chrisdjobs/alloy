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

// flutter_quick_video_encoder 1.7.2 is the latest release and still compiles
// its Android module against API 33, while the Flutter embedding and AndroidX
// it links against require 34+. The release AAR metadata check fails on that
// mismatch before the app is built. A library compiled against a newer SDK
// stays backward compatible, so this raises only that module to the app's
// compileSdk. The Android extension is configured reflectively because the AGP
// classes are not on the root buildscript classpath.
subprojects {
    if (name != "flutter_quick_video_encoder") return@subprojects
    afterEvaluate {
        val android = extensions.findByName("android") ?: return@afterEvaluate
        val setCompileSdk =
            android.javaClass.methods.firstOrNull { method ->
                (method.name == "setCompileSdk" || method.name == "compileSdkVersion") &&
                    method.parameterTypes.size == 1 &&
                    (method.parameterTypes[0] == Int::class.javaPrimitiveType ||
                        method.parameterTypes[0] == Int::class.javaObjectType)
            } ?: return@afterEvaluate
        setCompileSdk.invoke(android, 37)
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
