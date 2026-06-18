plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // ✅ Add the Google Services plugin for Firebase
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    // Namespace must match your package / Firebase configuration
    namespace = "com.example.smartcarparking"

    // Use explicit SDK / NDK versions to satisfy all plugins
    compileSdk = 35
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // Your app’s unique ID (must match Firebase)
        applicationId = "com.example.smartcarparking"

        // Ensure compatibility with Firebase (requires minSdk >= 23)
        minSdk = 23
        targetSdk = 35

        // Keep Flutter-managed versioning
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Signing with debug keys for now; change later for release build
            signingConfig = signingConfigs.getByName("debug")
        }
    }
    
}

flutter {
    source = "../.."
}

// Fix: Copy APK to Flutter location - ensure it's there before Flutter checks
afterEvaluate {
    val androidAppDir = projectDir
    val androidDir = androidAppDir.parentFile
    val flutterProjectRoot = androidDir.parentFile
    val flutterApkDir = file("${flutterProjectRoot}/build/app/outputs/flutter-apk")
    flutterApkDir.mkdirs()
    
    // Hook into the task that actually creates the APK
    tasks.named("packageDebug") {
        doLast {
            val apkSource = file("${layout.buildDirectory.get()}/outputs/apk/debug/app-debug.apk")
            val apkTarget = file("${flutterApkDir}/app.apk")
            
            if (apkSource.exists()) {
                flutterApkDir.mkdirs()
                apkSource.copyTo(apkTarget, overwrite = true)
            }
        }
    }
    
    // Also ensure assembleDebug copies it
    tasks.named("assembleDebug") {
        doLast {
            val apkSource = file("${layout.buildDirectory.get()}/outputs/apk/debug/app-debug.apk")
            val apkTarget = file("${flutterApkDir}/app.apk")
            
            if (apkSource.exists()) {
                flutterApkDir.mkdirs()
                apkSource.copyTo(apkTarget, overwrite = true)
            }
        }
    }
}
