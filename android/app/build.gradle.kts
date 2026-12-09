import com.android.build.api.variant.FilterConfiguration
import java.io.FileInputStream
import java.util.Properties

plugins {
   id("com.android.application")
   id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePath = rootProject.projectDir.parentFile.resolve("key.properties")
val minimumInstalledVersionCode = 2127
if (keystorePath.exists()) {
   keystoreProperties.load(FileInputStream(keystorePath))
}

android {
   namespace = "com.hermesagent.hermes_android"
   compileSdk = 36

   compileOptions {
       sourceCompatibility = JavaVersion.VERSION_17
       targetCompatibility = JavaVersion.VERSION_17
       isCoreLibraryDesugaringEnabled = true
   }

   defaultConfig {
       check(flutter.versionCode > minimumInstalledVersionCode) {
           "versionCode ${flutter.versionCode} must be greater than " +
               "$minimumInstalledVersionCode to upgrade the accepted Hermes APK"
       }
       // Material You fork: a distinct id so it installs beside upstream.
       // The Kotlin namespace stays upstream's to keep rebases cheap.
       applicationId = "com.ryderdavid.hermes_you"
       minSdk = 24
       targetSdk = 36
       versionCode = flutter.versionCode
       versionName = flutter.versionName
       manifestPlaceholders["appLabel"] = "Hermes"
       testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
   }

   // The hostile page for the trusted-host WebView test. It is packaged
   // only into the instrumentation test APK, never into the app.
   sourceSets.getByName("androidTest").assets.srcDir("../../assets/trusted_host_test")

   signingConfigs {
       create("release") {
           if (keystoreProperties.containsKey("storeFile")) {
               storeFile = file(keystoreProperties["storeFile"] as String)
               storePassword = keystoreProperties["storePassword"] as String
               keyAlias = keystoreProperties["keyAlias"] as String
               keyPassword = keystoreProperties["keyPassword"] as String
           }
       }
   }

   buildTypes {
       debug {
           // The guarded Flutter versionCode is the base. The F-Droid ABI-split
           // block below derives per-ABI codes as base * 10 + ABI code; CI
           // verifies the packaged arm64 code against that scheme.
           applicationIdSuffix = ".dev"
           versionNameSuffix = "-dev"
           manifestPlaceholders["appLabel"] = "Hermes Dev"
       }
       // Flutter's plugin made `profile` from `debug` before the suffix above
       // was set, so it would install as the release id and, with the debug
       // key, make `flutter run --profile` uninstall the owner's app. Profile
       // builds (the Step 0 measurement, scripts/s0b_workspace_bench.py) get
       // their own id instead.
       getByName("profile") {
           applicationIdSuffix = ".profile"
           versionNameSuffix = "-profile"
           manifestPlaceholders["appLabel"] = "Hermes Profile"
       }
       release {
           // CI/local analysis may build a release artifact without access to
           // the private distribution keystore. Never fall back to the debug
           // key: leave the APK explicitly unsigned until the real
           // key.properties file is supplied.
           if (keystorePath.exists()) {
               signingConfig = signingConfigs.getByName("release")
           }
       }
   }

   dependenciesInfo {
       includeInApk = false
       includeInBundle = false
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

// F-Droid ABI split: version codes are derived per ABI as base * 10 + abiCode,
// with armeabi-v7a < arm64-v8a < x86_64 as required by fdroiddata.
// Set in onVariants: Flutter 3.50's plugin sets each split output to
// ABI * 1000 + base there, and a block in the app's script runs after it and
// wins. The old applicationVariants override multiplied Flutter's already
// offset code (42852 instead of 22852).
val abiCodes = mapOf("armeabi-v7a" to 1, "arm64-v8a" to 2, "x86_64" to 3)
androidComponents {
    onVariants { variant ->
        variant.outputs.forEach { output ->
            val abi = output.filters
                .find { it.filterType == FilterConfiguration.FilterType.ABI }
                ?.identifier
            val abiVersionCode = abiCodes[abi]
            if (abiVersionCode != null) {
                output.versionCode.set(flutter.versionCode * 10 + abiVersionCode)
            }
        }
    }
}

dependencies {
   coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
   // Material You fork: themed launch splash on every API level.
   implementation("androidx.core:core-splashscreen:1.0.1")
   // Origin-scoped WebView messaging for the trusted host view, and
   // WebViewCompat.startUpWebView (placement rule W2: 1.17.x or later).
   // Newer than the 1.15.0 webview_flutter_android asks for; Gradle
   // resolves both to this one.
   implementation("androidx.webkit:webkit:1.17.1")
   androidTestImplementation("androidx.test:runner:1.7.0")
   androidTestImplementation("androidx.test.ext:junit:1.3.0")
   constraints {
       // The integration_test dev plugin (debug and profile only, never
       // release) pulls androidx.test:runner 1.3.0 into the debug app, and
       // AGP pins the androidTest classpath to the app's versions. Raise the
       // debug app to the test APK's runner so connectedDebugAndroidTest
       // resolves. Profile (the S0b bench) keeps what integration_test asks.
       debugImplementation("androidx.test:runner:1.7.0") {
           because("androidTest needs runner 1.7.0; integration_test pins 1.3.0")
       }
   }
}
