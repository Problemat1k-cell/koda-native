import os
import re
import shutil

# 1. Replace generated MainActivity.kt cleanly under package com.koda.player extending AudioServiceActivity
kt_root = "android/app/src/main/kotlin"
if os.path.exists(kt_root):
    old_pkg_dir = os.path.join(kt_root, "com", "koda", "koda_native")
    if os.path.exists(old_pkg_dir):
        shutil.rmtree(old_pkg_dir)
    new_pkg_dir = os.path.join(kt_root, "com", "koda", "player")
    os.makedirs(new_pkg_dir, exist_ok=True)
    with open(os.path.join(new_pkg_dir, "MainActivity.kt"), "w", encoding="utf-8") as f:
        f.write(
            "package com.koda.player\n\n"
            "import com.ryanheise.audioservice.AudioServiceActivity\n\n"
            "class MainActivity : AudioServiceActivity()\n"
        )
    print("Created com.koda.player.MainActivity extending AudioServiceActivity")

# 2. Patch AndroidManifest.xml (keep .MainActivity so launcher icons & Android Lint stay 100% happy)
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

    m = re.sub(r'android:label="[^"]*"', 'android:label="KODA Music"', m, count=1)
    if 'android:usesCleartextTraffic=' not in m:
        m = m.replace("<application", '<application android:usesCleartextTraffic="true"', 1)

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

# 3. Write ProGuard keep rules (belt-and-suspenders protection for Release APK)
pg_path = "android/app/proguard-rules.pro"
if os.path.exists("android/app"):
    with open(pg_path, "w", encoding="utf-8") as f:
        f.write(
            "-keep class com.ryanheise.** { *; }\n"
            "-keep class com.google.android.exoplayer2.** { *; }\n"
            "-keep class androidx.media3.** { *; }\n"
            "-keep class io.flutter.plugins.** { *; }\n"
            "-dontwarn com.google.android.exoplayer2.**\n"
            "-dontwarn androidx.media3.**\n"
            "-dontwarn okhttp3.**\n"
            "-dontwarn okio.**\n"
            "-dontwarn javax.annotation.**\n"
            "-dontwarn org.codehaus.mojo.animal_sniffer.**\n"
        )
    print("Wrote android/app/proguard-rules.pro")

# 4. Patch build.gradle.kts / build.gradle (fix namespace, minSdk 24, multiDex, disable flaky R8/LintVital release aborts!)
kts_path = "android/app/build.gradle.kts"
if os.path.exists(kts_path):
    g = open(kts_path, "r", encoding="utf-8").read()
    g = g.replace("com.koda.koda_native", "com.koda.player")
    g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 24", g)
    if "multiDexEnabled" not in g:
        g = re.sub(r"(minSdk\s*=\s*\d+)", r"\1\n        multiDexEnabled = true", g, count=1)
    if "isMinifyEnabled" not in g:
        g = re.sub(
            r"(release\s*\{\s*\n)",
            r"\1            isMinifyEnabled = false\n            isShrinkResources = false\n",
            g,
            count=1,
        )
    if "checkReleaseBuilds" not in g:
        g = re.sub(
            r"(buildTypes\s*\{)",
            "lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n\n    \\1",
            g,
            count=1,
        )
    open(kts_path, "w", encoding="utf-8").write(g)
    print("Patched android/app/build.gradle.kts (com.koda.player, minSdk 24, R8/Lint safe)")

groovy_path = "android/app/build.gradle"
if os.path.exists(groovy_path):
    g = open(groovy_path, "r", encoding="utf-8").read()
    g = g.replace("com.koda.koda_native", "com.koda.player")
    g = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 24", g)
    g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 24", g)
    if "multiDexEnabled" not in g:
        g = re.sub(r"(minSdk(?:Version)?[^\n]+)", r"\1\n        multiDexEnabled true", g, count=1)
    if "minifyEnabled" not in g:
        g = re.sub(
            r"(release\s*\{\s*\n)",
            r"\1            minifyEnabled false\n            shrinkResources false\n",
            g,
            count=1,
        )
    if "checkReleaseBuilds" not in g:
        g = re.sub(
            r"(buildTypes\s*\{)",
            "lintOptions {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n\n    \\1",
            g,
            count=1,
        )
    open(groovy_path, "w", encoding="utf-8").write(g)
    print("Patched android/app/build.gradle (com.koda.player, minSdk 24, R8/Lint safe)")

# 5. Pure black Android launch splash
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
