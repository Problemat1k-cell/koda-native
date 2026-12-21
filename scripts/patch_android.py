import os
import re

man_path = "android/app/src/main/AndroidManifest.xml"
if os.path.exists(man_path):
    m = open(man_path, "r", encoding="utf-8").read()
    if 'xmlns:tools=' not in m:
        m = m.replace(
            'xmlns:android="http://schemas.android.com/apk/res/android"',
            'xmlns:android="http://schemas.android.com/apk/res/android" xmlns:tools="http://schemas.android.com/tools"',
            1,
        )

    perms = [
        "android.permission.INTERNET",
        "android.permission.WAKE_LOCK",
        "android.permission.FOREGROUND_SERVICE",
        "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
        "android.permission.POST_NOTIFICATIONS",
        "android.permission.ACCESS_NETWORK_STATE",
    ]
    perm_block = "\n".join(
        f'    <uses-permission android:name="{p}" />' for p in perms if p not in m
    )
    if perm_block:
        m = m.replace("<application", perm_block + "\n    <application", 1)

    m = re.sub(r'android:label="[^"]*"', 'android:label="KODA Native"', m, count=1)
    if 'android:usesCleartextTraffic=' not in m:
        m = m.replace("<application", '<application android:usesCleartextTraffic="true"', 1)

    m = m.replace('android:name="com.ryanheise.audioservice.AudioServiceActivity"', 'android:name="com.koda.player.MainActivity"')
    m = m.replace('android:name=".MainActivity"', 'android:name="com.koda.player.MainActivity"')

    service_xml = """
        <service
            android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true"
            tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService" />
            </intent-filter>
        </service>
        <receiver
            android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true"
            tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON" />
            </intent-filter>
        </receiver>
"""
    if 'android:name="com.ryanheise.audioservice.AudioService"' not in m:
        m = m.replace("</application>", service_xml + "    </application>", 1)

    open(man_path, "w", encoding="utf-8").write(m)
    print("Patched AndroidManifest.xml cleanly")

# Use valid Java package name com.koda.player ('native' is a reserved Java keyword!)
for gpath in ["android/app/build.gradle.kts", "android/app/build.gradle"]:
    if not os.path.exists(gpath):
        continue
    g = open(gpath, "r", encoding="utf-8").read()
    g = g.replace("com.koda.koda_native", "com.koda.player")
    g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 24", g)
    g = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 24", g)
    open(gpath, "w", encoding="utf-8").write(g)
    print(f"Patched {gpath} -> minSdk 24, namespace/applicationId com.koda.player")

# Set Android launch background to pure black (#000000)
for lb_path in [
    "android/app/src/main/res/drawable/launch_background.xml",
    "android/app/src/main/res/drawable-v21/launch_background.xml",
]:
    if os.path.exists(lb_path):
        open(lb_path, "w", encoding="utf-8").write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <item android:drawable="@android:color/black" />\n'
            '</layer-list>\n'
        )
        print(f"Patched {lb_path} -> pure black")

# Java bridge keeps Bluetooth support without depending on the app's Kotlin compiler.
from pathlib import Path
for language in ("java", "kotlin"):
    source_root = Path("android/app/src/main") / language
    if source_root.exists():
        for existing in source_root.rglob("MainActivity.*"):
            if existing.suffix in (".java", ".kt"):
                existing.unlink()
target = Path("android/app/src/main/java/com/koda/player/MainActivity.java")
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text("""package com.koda.player;

import android.content.Intent;
import android.provider.Settings;
import com.ryanheise.audioservice.AudioServiceActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends AudioServiceActivity {
    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(),
                "com.koda.player/routes").setMethodCallHandler((call, result) -> {
            if (!"bluetooth".equals(call.method)) {
                result.notImplemented();
                return;
            }
            try {
                startActivity(new Intent(Settings.ACTION_BLUETOOTH_SETTINGS));
                result.success(null);
            } catch (Exception e) {
                result.error("ROUTE", e.getMessage(), null);
            }
        });
    }
}
""", encoding="utf-8")
print("Generated Java AudioService activity with Bluetooth route bridge")

# Validate generated application ID and manifest before starting Gradle.
import xml.etree.ElementTree as ET
android_ns = "{http://schemas.android.com/apk/res/android}"
root = ET.parse(man_path).getroot()
application = root.find("application")
assert application is not None, "Missing Android application"
assert any(a.get(android_ns + "name") == "com.koda.player.MainActivity"
           for a in application.findall("activity")), "MainActivity registration missing"
assert any(a.get(android_ns + "name") == "com.ryanheise.audioservice.AudioService"
           for a in application.findall("service")), "AudioService registration missing"
assert any("com.koda.player" in Path(g).read_text(encoding="utf-8")
           for g in ("android/app/build.gradle.kts", "android/app/build.gradle")
           if Path(g).exists()), "KODA application ID missing"

# Legacy plugins still need the old Android DSL and Kotlin Gradle plugin on AGP 9.
props = Path("android/gradle.properties")
text = props.read_text(encoding="utf-8") if props.exists() else ""
for key in ("android.builtInKotlin", "android.newDsl"):
    text = re.sub(r"(?m)^\s*" + re.escape(key) + r"\s*=.*$", "", text)
    text += "\n" + key + "=false\n"
props.write_text(text, encoding="utf-8")
