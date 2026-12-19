"""Patches generated AndroidManifest.xml and build.gradle.kts for DUO Release APK."""
from pathlib import Path

manifest_path = Path("android/app/src/main/AndroidManifest.xml")
manifest = manifest_path.read_text(encoding="utf-8")

PERMS = """    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO"/>
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>
"""

if "android.permission.RECORD_AUDIO" not in manifest:
    manifest = manifest.replace("<application", PERMS + "    <application", 1)
manifest = manifest.replace('android:label="duo_mobile"', 'android:label="DUO"')
manifest_path.write_text(manifest, encoding="utf-8")

gradle_path = Path("android/app/build.gradle.kts")
if gradle_path.exists():
    gradle = gradle_path.read_text(encoding="utf-8")
    gradle = gradle.replace("minSdk = flutter.minSdkVersion", "minSdk = 23")
    gradle = gradle.replace("compileSdk = flutter.compileSdkVersion", "compileSdk = 36")
    gradle_path.write_text(gradle, encoding="utf-8")

main_act = Path("android/app/src/main/kotlin/app/duo/messenger/duo_mobile/MainActivity.kt")
if main_act.exists():
    main_act.write_text(
        """package app.duo.messenger.duo_mobile

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.duo.messenger/security")
            .setMethodCallHandler { call, result ->
                if (call.method == "setSecureScreen") {
                    val secure = call.arguments as? Boolean ?: false
                    runOnUiThread {
                        if (secure) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
""",
        encoding="utf-8",
    )

print("Patched AndroidManifest.xml, build.gradle.kts, and FLAG_SECURE MainActivity.kt cleanly.")
