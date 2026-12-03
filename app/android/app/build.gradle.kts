import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 正式签名配置：从 android/key.properties 读取，keystore 放在 android/ 下。
// 两个文件都已在 .gitignore 里排除，不会误提交。
// key.properties 不存在时（比如 CI 环境）回退到 debug 签名，保证构建不中断。
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.love.love_stars"
    compileSdk = flutter.compileSdkVersion
    // 本项目没有原生 C/C++ 代码，不声明 ndkVersion。
    // 一旦写了这一行，AGP 就会强制下载 NDK 28.2（约 2GB），构建会卡在下载上。
    // 之前需要 NDK 是因为 shared_preferences_android 2.5.x 依赖 jni 包，
    // 已在 pubspec.yaml 里用 dependency_overrides 锁回 2.4.28（纯 Java 实现）。
    // ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.love.love_stars"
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
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = rootProject.file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // 有 key.properties 就用正式签名；没有则回退 debug（CI 或别人克隆仓库时不中断构建）。
            // 注意：debug 签名的包换正式签名后必须卸载重装，否则签名冲突装不上。
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    // AGP 8.x 自带的 Lint 在这个项目上会崩（JavaDocParser.parseDataItem 抛
    // NoSuchMethodError，是 AGP/Kotlin 版本不匹配的已知问题），
    // 而 Flutter 的 release 构建默认会跑 lintVitalRelease，直接把构建打断。
    // 我们的代码正确性由 `flutter analyze` 保证，这里关掉 release 的 lint。
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
