import os
import re
import shutil

# 1. Replace MainActivity.kt under clean package com.koda.player extending AudioServiceActivity
#    with real native EnvironmentalReverb (fallback PresetReverb) & Virtualizer DSP bridge!
kt_root = "android/app/src/main/kotlin"
if os.path.exists(kt_root):
    old_pkg_dir = os.path.join(kt_root, "com", "koda", "koda_native")
    if os.path.exists(old_pkg_dir):
        shutil.rmtree(old_pkg_dir)
    new_pkg_dir = os.path.join(kt_root, "com", "koda", "player")
    os.makedirs(new_pkg_dir, exist_ok=True)
    kt_code = """package com.koda.player

import android.media.audiofx.EnvironmentalReverb
import android.media.audiofx.PresetReverb
import android.media.audiofx.Virtualizer
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var attachedSessionId: Int = -1
    private var envReverb: EnvironmentalReverb? = null
    private var presetReverb: PresetReverb? = null
    private var virtualizer: Virtualizer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.koda.player/fx")
            .setMethodCallHandler { call, result ->
                if (call.method == "setAudioDsp") {
                    val sessionId = (call.argument<Int>("sessionId")) ?: 0
                    val reverbMix = (call.argument<Double>("reverbMix")) ?: 0.0
                    val spaceMode = (call.argument<String>("spaceMode")) ?: "normal"
                    applyNativeAudioFx(sessionId, reverbMix, spaceMode)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun releaseFx() {
        try { envReverb?.release() } catch (_: Throwable) {}
        try { presetReverb?.release() } catch (_: Throwable) {}
        try { virtualizer?.release() } catch (_: Throwable) {}
        envReverb = null
        presetReverb = null
        virtualizer = null
        attachedSessionId = -1
    }

    private fun ensureAttached(sessionId: Int) {
        if (sessionId <= 0 || sessionId == attachedSessionId) return
        releaseFx()
        attachedSessionId = sessionId
        try {
            envReverb = EnvironmentalReverb(0, sessionId)
        } catch (_: Throwable) {
            try {
                presetReverb = PresetReverb(0, sessionId)
            } catch (_: Throwable) {}
        }
        try {
            virtualizer = Virtualizer(0, sessionId)
        } catch (_: Throwable) {}
    }

    private fun applyNativeAudioFx(sessionId: Int, reverbMix: Double, spaceMode: String) {
        if (sessionId <= 0) return
        ensureAttached(sessionId)

        val spaceReverbFloor = when (spaceMode) {
            "16d" -> 24.0
            "8d" -> 14.0
            else -> 0.0
        }
        val effectiveMix = maxOf(reverbMix.coerceIn(0.0, 100.0), spaceReverbFloor)
        val reverbOn = effectiveMix > 1.0

        try {
            envReverb?.let { rev ->
                rev.enabled = reverbOn
                if (reverbOn) {
                    val norm = effectiveMix / 100.0
                    rev.roomLevel = (-2000.0 + norm * 1900.0).toInt().toShort()
                    rev.reverbLevel = (-1600.0 + norm * 2000.0).toInt().toShort()
                    rev.decayTime = (800.0 + norm * 3200.0).toInt()
                    rev.diffusion = 1000.toShort()
                    rev.density = 1000.toShort()
                }
            } ?: presetReverb?.let { prev ->
                prev.enabled = reverbOn
                if (reverbOn) {
                    prev.preset = when {
                        effectiveMix >= 65.0 -> PresetReverb.PRESET_LARGEHALL
                        effectiveMix >= 35.0 -> PresetReverb.PRESET_MEDIUMHALL
                        else -> PresetReverb.PRESET_SMALLROOM
                    }
                }
            }
        } catch (_: Throwable) {}

        try {
            virtualizer?.let { virt ->
                val spaceOn = spaceMode == "8d" || spaceMode == "16d"
                virt.enabled = spaceOn
                if (spaceOn && virt.strengthSupported) {
                    val strength: Short = if (spaceMode == "16d") 1000 else 700
                    virt.setStrength(strength)
                }
            }
        } catch (_: Throwable) {}
    }

    override fun onDestroy() {
        releaseFx()
        super.onDestroy()
    }
}
"""
    with open(os.path.join(new_pkg_dir, "MainActivity.kt"), "w", encoding="utf-8") as f:
        f.write(kt_code)
    print("Created com.koda.player.MainActivity with AudioServiceActivity + Native Reverb/Virtualizer DSP")

# 2. Patch AndroidManifest.xml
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
        "android.permission.MODIFY_AUDIO_SETTINGS",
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

# 3. ProGuard keep rules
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

# 4. Patch build.gradle.kts / build.gradle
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
    print("Patched android/app/build.gradle.kts")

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
    print("Patched android/app/build.gradle")

# 5. Pure OLED black Android splash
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
