import os
import re
import shutil

kt_root = "android/app/src/main/kotlin"
if os.path.exists(kt_root):
    old_pkg_dir = os.path.join(kt_root, "com", "koda", "koda_native")
    if os.path.exists(old_pkg_dir):
        shutil.rmtree(old_pkg_dir)
    new_pkg_dir = os.path.join(kt_root, "com", "koda", "player")
    os.makedirs(new_pkg_dir, exist_ok=True)

    kt_code = """package com.koda.player

import android.content.Intent
import android.media.audiofx.EnvironmentalReverb
import android.media.audiofx.PresetReverb
import android.media.audiofx.Virtualizer
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    companion object {
        @Volatile
        var systemChannel: MethodChannel? = null
        @Volatile
        var pendingAction: String? = null

        fun dispatchWidgetOrShortcutAction(action: String) {
            pendingAction = action
            systemChannel?.let { ch ->
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    ch.invokeMethod("onSystemAction", action)
                }
            }
        }
    }

    private var attachedSessionId: Int = -1
    private var envReverb: EnvironmentalReverb? = null
    private var presetReverb: PresetReverb? = null
    private var virtualizer: Virtualizer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        handleIncomingIntent(intent)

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

        val sysCh = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.koda.player/system")
        systemChannel = sysCh
        sysCh.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialAction" -> {
                    val act = pendingAction
                    pendingAction = null
                    result.success(act)
                }
                "updateWidget" -> {
                    val title = call.argument<String>("title") ?: "KODA Music"
                    val artist = call.argument<String>("artist") ?: "Моя волна"
                    val cover = call.argument<String>("cover") ?: ""
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                    KodaWidgetProvider.saveAndUpdate(applicationContext, title, artist, cover, isPlaying)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingIntent(intent)
    }

    private fun handleIncomingIntent(intent: Intent?) {
        val act = intent?.getStringExtra("koda_action")
            ?: intent?.data?.host
            ?: return
        if (act.isNotEmpty()) {
            dispatchWidgetOrShortcutAction(act)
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
            envReverb = null
            try {
                presetReverb = PresetReverb(0, sessionId)
            } catch (_: Throwable) {
                presetReverb = null
            }
        }
        try {
            virtualizer = Virtualizer(0, sessionId)
        } catch (_: Throwable) {
            virtualizer = null
        }
    }

    private fun applyNativeAudioFx(sessionId: Int, reverbMix: Double, spaceMode: String) {
        ensureAttached(sessionId)
        val mix = reverbMix.coerceIn(0.0, 100.0)
        val enableRev = mix > 1.0

        try {
            val env = envReverb
            if (env != null) {
                env.enabled = enableRev
                if (enableRev) {
                    val norm = (mix / 100.0)
                    val roomMb = (-2400 + (norm * 2300)).toInt().coerceIn(-3000, 0).toShort()
                    val reverbMb = (-1600 + (norm * 2800)).toInt().coerceIn(-2000, 1400).toShort()
                    val decayMs = (700 + (norm * 4200)).toInt().coerceIn(500, 6000)
                    env.roomLevel = roomMb
                    env.reverbLevel = reverbMb
                    env.decayTime = decayMs
                    env.diffusion = 1000
                    env.density = 1000
                }
            } else {
                val pr = presetReverb
                if (pr != null) {
                    pr.enabled = enableRev
                    if (enableRev) {
                        pr.preset = when {
                            mix < 35.0 -> PresetReverb.PRESET_MEDIUMROOM
                            mix < 70.0 -> PresetReverb.PRESET_LARGEHALL
                            else -> PresetReverb.PRESET_PLATE
                        }
                    }
                }
            }
        } catch (_: Throwable) {}

        try {
            val virt = virtualizer
            if (virt != null) {
                val strength: Short = when (spaceMode) {
                    "8d" -> 700
                    "16d" -> 1000
                    else -> 0
                }
                virt.enabled = strength > 0
                if (strength > 0 && virt.strengthSupported) {
                    virt.setStrength(strength)
                }
            }
        } catch (_: Throwable) {}
    }

    override fun onDestroy() {
        systemChannel = null
        releaseFx()
        super.onDestroy()
    }
}
"""
    with open(os.path.join(new_pkg_dir, "MainActivity.kt"), "w", encoding="utf-8") as f:
        f.write(kt_code)

    widget_kt = """package com.koda.player

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.widget.RemoteViews
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

class KodaWidgetProvider : AppWidgetProvider() {
    companion object {
        private const val PREFS = "koda_widget_prefs"
        private const val ACTION_PREV = "com.koda.player.WIDGET_PREV"
        private const val ACTION_TOGGLE = "com.koda.player.WIDGET_TOGGLE"
        private const val ACTION_NEXT = "com.koda.player.WIDGET_NEXT"
        private val executor = Executors.newSingleThreadExecutor()

        @Volatile
        private var cachedCoverUrl: String = ""
        @Volatile
        private var cachedBitmap: Bitmap? = null

        fun saveAndUpdate(
            context: Context,
            title: String,
            artist: String,
            coverUrl: String,
            isPlaying: Boolean
        ) {
            val sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            sp.edit()
                .putString("title", title)
                .putString("artist", artist)
                .putString("cover", coverUrl)
                .putBoolean("isPlaying", isPlaying)
                .apply()

            refreshAllWidgets(context)

            if (coverUrl.startsWith("http") && coverUrl != cachedCoverUrl) {
                executor.execute {
                    val bmp = fetchRoundedBitmap(coverUrl)
                    if (bmp != null) {
                        cachedCoverUrl = coverUrl
                        cachedBitmap = bmp
                        refreshAllWidgets(context)
                    }
                }
            }
        }

        fun refreshAllWidgets(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, KodaWidgetProvider::class.java))
            if (ids.isEmpty()) return
            val sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val title = sp.getString("title", "Моя волна") ?: "Моя волна"
            val artist = sp.getString("artist", "KODA Music") ?: "KODA Music"
            val isPlaying = sp.getBoolean("isPlaying", false)

            for (id in ids) {
                val views = buildViews(context, title, artist, isPlaying)
                mgr.updateAppWidget(id, views)
            }
        }

        private fun buildViews(
            context: Context,
            title: String,
            artist: String,
            isPlaying: Boolean
        ): RemoteViews {
            val res = context.resources
            val pkg = context.packageName
            val layoutId = res.getIdentifier("koda_widget", "layout", pkg)
            val views = RemoteViews(pkg, layoutId)

            val titleId = res.getIdentifier("koda_w_title", "id", pkg)
            val artistId = res.getIdentifier("koda_w_artist", "id", pkg)
            val coverId = res.getIdentifier("koda_w_cover", "id", pkg)
            val playId = res.getIdentifier("koda_w_play", "id", pkg)
            val prevId = res.getIdentifier("koda_w_prev", "id", pkg)
            val nextId = res.getIdentifier("koda_w_next", "id", pkg)
            val rootId = res.getIdentifier("koda_w_root", "id", pkg)

            views.setTextViewText(titleId, title)
            views.setTextViewText(artistId, artist)
            views.setTextViewText(playId, if (isPlaying) "❚❚" else "▶")

            val bmp = cachedBitmap
            if (bmp != null) {
                views.setImageViewBitmap(coverId, bmp)
            } else {
                val iconRes = res.getIdentifier("ic_launcher", "mipmap", pkg)
                if (iconRes != 0) views.setImageViewResource(coverId, iconRes)
            }

            val openIntent = Intent(context, MainActivity::class.java).apply {
                putExtra("koda_action", "open_player")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val openPi = PendingIntent.getActivity(
                context, 10, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(rootId, openPi)

            views.setOnClickPendingIntent(prevId, broadcastPi(context, ACTION_PREV, 11))
            views.setOnClickPendingIntent(playId, broadcastPi(context, ACTION_TOGGLE, 12))
            views.setOnClickPendingIntent(nextId, broadcastPi(context, ACTION_NEXT, 13))
            return views
        }

        private fun broadcastPi(context: Context, action: String, code: Int): PendingIntent {
            val intent = Intent(context, KodaWidgetProvider::class.java).apply {
                this.action = action
            }
            return PendingIntent.getBroadcast(
                context, code, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun fetchRoundedBitmap(urlStr: String): Bitmap? {
            return try {
                val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 5000
                    readTimeout = 5000
                    setRequestProperty("User-Agent", "Mozilla/5.0")
                }
                val raw = conn.inputStream.use { BitmapFactory.decodeStream(it) } ?: return null
                val scaled = Bitmap.createScaledBitmap(raw, 180, 180, true)
                val out = Bitmap.createBitmap(180, 180, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(out)
                val paint = Paint(Paint.ANTI_ALIAS_FLAG)
                val rect = Rect(0, 0, 180, 180)
                canvas.drawRoundRect(RectF(rect), 28f, 28f, paint)
                paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
                canvas.drawBitmap(scaled, rect, rect, paint)
                out
            } catch (_: Throwable) {
                null
            }
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        refreshAllWidgets(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_PREV -> MainActivity.dispatchWidgetOrShortcutAction("widget_prev")
            ACTION_TOGGLE -> MainActivity.dispatchWidgetOrShortcutAction("widget_toggle")
            ACTION_NEXT -> MainActivity.dispatchWidgetOrShortcutAction("widget_next")
        }
    }
}
"""
    with open(os.path.join(new_pkg_dir, "KodaWidgetProvider.kt"), "w", encoding="utf-8") as f:
        f.write(widget_kt)
    print("Created com.koda.player.MainActivity + KodaWidgetProvider (Android Home Screen Widget + Shortcuts + DSP)")

res_root = "android/app/src/main/res"
if os.path.exists(res_root):
    for sub in ["xml", "layout", "drawable", "values"]:
        os.makedirs(os.path.join(res_root, sub), exist_ok=True)

    open(os.path.join(res_root, "values", "koda_strings.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<resources>\n'
        '    <string name="koda_sc_wave">Слушать Мою волну</string>\n'
        '    <string name="koda_sc_downloads">Открыть скачанное</string>\n'
        '    <string name="koda_sc_search">Поиск</string>\n'
        '    <string name="koda_sc_likes">Мне нравится</string>\n'
        '    <string name="koda_widget_label">KODA Плеер</string>\n'
        '</resources>\n'
    )

    open(os.path.join(res_root, "xml", "shortcuts.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shortcuts xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <shortcut android:shortcutId="wave" android:enabled="true" android:icon="@mipmap/ic_launcher" android:shortcutShortLabel="@string/koda_sc_wave">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://wave" />\n'
        '    </shortcut>\n'
        '    <shortcut android:shortcutId="downloads" android:enabled="true" android:icon="@mipmap/ic_launcher" android:shortcutShortLabel="@string/koda_sc_downloads">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://downloads" />\n'
        '    </shortcut>\n'
        '    <shortcut android:shortcutId="search" android:enabled="true" android:icon="@mipmap/ic_launcher" android:shortcutShortLabel="@string/koda_sc_search">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://search" />\n'
        '    </shortcut>\n'
        '    <shortcut android:shortcutId="likes" android:enabled="true" android:icon="@mipmap/ic_launcher" android:shortcutShortLabel="@string/koda_sc_likes">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://likes" />\n'
        '    </shortcut>\n'
        '</shortcuts>\n'
    )

    open(os.path.join(res_root, "drawable", "koda_widget_bg.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">\n'
        '    <solid android:color="#EE101115" />\n'
        '    <corners android:radius="24dp" />\n'
        '    <stroke android:width="1dp" android:color="#26FFFFFF" />\n'
        '</shape>\n'
    )

    open(os.path.join(res_root, "drawable", "koda_widget_btn_bg.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="oval">\n'
        '    <solid android:color="#FFFFFFFF" />\n'
        '</shape>\n'
    )

    open(os.path.join(res_root, "layout", "koda_widget.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:id="@+id/koda_w_root"\n'
        '    android:layout_width="match_parent"\n'
        '    android:layout_height="match_parent"\n'
        '    android:background="@drawable/koda_widget_bg"\n'
        '    android:gravity="center_vertical"\n'
        '    android:orientation="horizontal"\n'
        '    android:padding="12dp">\n'
        '    <ImageView\n'
        '        android:id="@+id/koda_w_cover"\n'
        '        android:layout_width="56dp"\n'
        '        android:layout_height="56dp"\n'
        '        android:scaleType="centerCrop"\n'
        '        android:src="@mipmap/ic_launcher" />\n'
        '    <LinearLayout\n'
        '        android:layout_width="0dp"\n'
        '        android:layout_height="wrap_content"\n'
        '        android:layout_weight="1"\n'
        '        android:layout_marginStart="12dp"\n'
        '        android:layout_marginEnd="8dp"\n'
        '        android:orientation="vertical">\n'
        '        <TextView\n'
        '            android:id="@+id/koda_w_title"\n'
        '            android:layout_width="match_parent"\n'
        '            android:layout_height="wrap_content"\n'
        '            android:ellipsize="end"\n'
        '            android:maxLines="1"\n'
        '            android:text="Моя волна"\n'
        '            android:textColor="#FFFFFFFF"\n'
        '            android:textSize="15sp"\n'
        '            android:textStyle="bold" />\n'
        '        <TextView\n'
        '            android:id="@+id/koda_w_artist"\n'
        '            android:layout_width="match_parent"\n'
        '            android:layout_height="wrap_content"\n'
        '            android:layout_marginTop="2dp"\n'
        '            android:ellipsize="end"\n'
        '            android:maxLines="1"\n'
        '            android:text="KODA Music"\n'
        '            android:textColor="#B3EBEBF5"\n'
        '            android:textSize="12sp" />\n'
        '    </LinearLayout>\n'
        '    <TextView\n'
        '        android:id="@+id/koda_w_prev"\n'
        '        android:layout_width="34dp"\n'
        '        android:layout_height="34dp"\n'
        '        android:gravity="center"\n'
        '        android:text="⏮"\n'
        '        android:textColor="#D9FFFFFF"\n'
        '        android:textSize="15sp" />\n'
        '    <TextView\n'
        '        android:id="@+id/koda_w_play"\n'
        '        android:layout_width="38dp"\n'
        '        android:layout_height="38dp"\n'
        '        android:layout_marginStart="4dp"\n'
        '        android:layout_marginEnd="4dp"\n'
        '        android:background="@drawable/koda_widget_btn_bg"\n'
        '        android:gravity="center"\n'
        '        android:text="▶"\n'
        '        android:textColor="#FF000000"\n'
        '        android:textSize="14sp"\n'
        '        android:textStyle="bold" />\n'
        '    <TextView\n'
        '        android:id="@+id/koda_w_next"\n'
        '        android:layout_width="34dp"\n'
        '        android:layout_height="34dp"\n'
        '        android:gravity="center"\n'
        '        android:text="⏭"\n'
        '        android:textColor="#D9FFFFFF"\n'
        '        android:textSize="15sp" />\n'
        '</LinearLayout>\n'
    )

    open(os.path.join(res_root, "xml", "koda_widget_info.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:initialLayout="@layout/koda_widget"\n'
        '    android:minWidth="250dp"\n'
        '    android:minHeight="68dp"\n'
        '    android:resizeMode="horizontal"\n'
        '    android:targetCellWidth="4"\n'
        '    android:targetCellHeight="1"\n'
        '    android:updatePeriodMillis="0"\n'
        '    android:widgetCategory="home_screen" />\n'
    )
    print("Created Android shortcuts.xml & KODA Music Home Screen Widget resources")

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

    shortcut_meta = (
        '\n            <meta-data android:name="android.app.shortcuts" android:resource="@xml/shortcuts" />\n'
        '            <intent-filter>\n'
        '                <action android:name="android.intent.action.VIEW" />\n'
        '                <category android:name="android.intent.category.DEFAULT" />\n'
        '                <category android:name="android.intent.category.BROWSABLE" />\n'
        '                <data android:scheme="koda" />\n'
        '            </intent-filter>\n'
    )
    if 'android.app.shortcuts' not in m:
        if '</activity>' in m:
            m = m.replace('</activity>', shortcut_meta + '        </activity>', 1)
        elif '/>' in m and '.MainActivity' in m:
            m = re.sub(
                r'(<activity[^>]*\.MainActivity[^>]*?)\s*/>',
                r'\1>' + shortcut_meta + '        </activity>',
                m,
                count=1,
            )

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
        <receiver
            android:name="com.koda.player.KodaWidgetProvider"
            android:label="@string/koda_widget_label"
            android:exported="true">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
                <action android:name="com.koda.player.WIDGET_PREV" />
                <action android:name="com.koda.player.WIDGET_TOGGLE" />
                <action android:name="com.koda.player.WIDGET_NEXT" />
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/koda_widget_info" />
        </receiver>
"""
    if 'android:name="com.ryanheise.audioservice.AudioService"' not in m:
        m = m.replace("</application>", service_xml + "    </application>", 1)

    open(man_path, "w", encoding="utf-8").write(m)
    print("Patched AndroidManifest.xml (+Shortcuts + KodaWidgetProvider)")

pg_path = "android/app/proguard-rules.pro"
if os.path.exists("android/app"):
    with open(pg_path, "w", encoding="utf-8") as f:
        f.write(
            "-keep class com.ryanheise.** { *; }\n"
            "-keep class com.koda.player.** { *; }\n"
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
