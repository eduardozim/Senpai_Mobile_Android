import java.nio.file.Files

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.senpai.senpaimobile"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Exigido pelo flutter_local_notifications (avisos de treino, D-049).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.senpai.senpaimobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // 26: exigido pelo pacote health (Health Connect, F5-A).
        minSdk = 26
        targetSdk = 37
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("com.github.pedroSG94.RootEncoder:library:2.4.3")
    implementation("com.github.pedroSG94.RootEncoder:encoder:2.4.3")
    implementation("com.github.pedroSG94.RootEncoder:rtsp:2.4.3")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    testImplementation("junit:junit:4.13.2")
}

flutter {
    source = "../.."
}

// Windows: o Google Drive, quando sincroniza a pasta do projeto, marca as pastas como somente leitura segundos depois
// de criadas, e o Java não consegue apagá-las ("Unable to delete directory", AccessDeniedException). A solução é deixar
// o projeto fora do Drive. Isto é só uma proteção parcial: tira o atributo das pastas de intermediates/assets antes das
// tarefas de assets; as outras pastas de build não são cobertas. Fora do Windows, não há atributo DOS: nada a fazer.
val assetsIntermediarios = layout.buildDirectory.dir("intermediates/assets")
tasks.matching { it.name.matches(Regex("(clean)?[mM]erge\\w*Assets")) }.configureEach {
    doFirst {
        val pasta = assetsIntermediarios.get().asFile
        if (pasta.exists() && System.getProperty("os.name").startsWith("Windows")) {
            pasta.walkTopDown().filter { it.isDirectory }.forEach {
                Files.setAttribute(it.toPath(), "dos:readonly", false)
            }
        }
    }
}
