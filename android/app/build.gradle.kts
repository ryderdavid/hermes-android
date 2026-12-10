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
       // Material You fork: one debug key for every build environment, committed in the repo
       // (debug keys are not secret). Without it each machine or Hermes sandbox makes its own,
       // and a debug build from one cannot update a debug install from another.
       getByName("debug") {
           storeFile = file("debug.keystore")
           storePassword = "android"
           keyAlias = "androiddebugkey"
           keyPassword = "android"
       }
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

// Material You fork: release signing goes through Hermes (hermes-agent change apk-signing-helper). The key
// lives in a private folder and the macOS Keychain, out of every repository. When key.properties is absent,
// a release build ends by running `hermes apk sign` on each unsigned APK (<name>-signed.apk beside it), in
// ascending ABI version-code order so the signer's no-downgrade rule accepts every split. Inside a Hermes
// project chat the Hermes home is out of reach, so this step only names the APKs to pass to sign_apk.
// A failed signing keeps the unsigned APK and does not fail the build.
val hermesSignRelease = tasks.register("hermesSignRelease") {
   group = "distribution"
   description = "Sign unsigned release APKs with `hermes apk sign`."
   val apkDir = layout.buildDirectory.dir("outputs/apk/release")
   val gradleSigns = keystorePath.exists()
   onlyIf { !gradleSigns }
   doLast {
       val order = listOf("armeabi-v7a", "arm64-v8a", "x86_64")
       val unsigned = apkDir.get().asFile
           .listFiles { f -> f.name.endsWith("-unsigned.apk") }.orEmpty()
           .sortedBy { f -> order.indexOfFirst { f.name.contains(it) } }
       if (unsigned.isEmpty()) return@doLast
       val userHome = System.getProperty("user.home")
       val hermesHome = File(System.getenv("HERMES_HOME")?.takeIf { it.isNotBlank() } ?: "$userHome/.hermes")
       val hermes = listOf(System.getenv("HERMES_BIN"), "$userHome/.local/bin/hermes", "/opt/homebrew/bin/hermes")
           .firstOrNull { it != null && File(it).canExecute() }
       if (hermes == null || !File(hermesHome, "config.yaml").canRead()) {
           logger.lifecycle("Release APK left unsigned: Hermes signing is not reachable here. " +
               "In a Hermes chat, call the sign_apk tool with: ${unsigned.joinToString { it.path }}")
           return@doLast
       }
       for (apk in unsigned) {
           // Builds may run with a private HOME (scripts/build_private_arm64_release.sh); the Keychain and
           // Hermes need the real one, which the JVM's user.home still names.
           val pb = ProcessBuilder(hermes, "apk", "sign", apk.path).redirectErrorStream(true)
           pb.environment()["HOME"] = userHome
           pb.environment()["HERMES_HOME"] = hermesHome.path
           val proc = pb.start()
           val out = proc.inputStream.bufferedReader().readText().lines()
               .filterNot { it.isBlank() || it.contains("1Password:") }.joinToString("\n")
           if (proc.waitFor() == 0) logger.lifecycle(out) else logger.warn("${apk.name} not signed: $out")
       }
   }
}
tasks.matching { it.name == "assembleRelease" }.configureEach { finalizedBy(hermesSignRelease) }
