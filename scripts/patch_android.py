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

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import java.io.File
import android.media.audiofx.EnvironmentalReverb
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import android.media.audiofx.PresetReverb
import android.media.audiofx.Virtualizer
import android.os.Build
import android.os.Bundle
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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableMaxRefreshRate()
    }

    override fun onResume() {
        super.onResume()
        enableMaxRefreshRate()
    }

    private fun enableMaxRefreshRate() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val disp = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else @Suppress("DEPRECATION") windowManager.defaultDisplay
                val modes = disp?.supportedModes ?: return
                val cur = disp.mode
                val best = modes
                    .filter { it.physicalWidth == cur.physicalWidth && it.physicalHeight == cur.physicalHeight }
                    .maxByOrNull { it.refreshRate } ?: return
                val params = window.attributes
                var changed = false
                if (params.preferredDisplayModeId != best.modeId) {
                    params.preferredDisplayModeId = best.modeId
                    changed = true
                }
                if (params.preferredRefreshRate != best.refreshRate) {
                    params.preferredRefreshRate = best.refreshRate
                    changed = true
                }
                if (changed) {
                    window.attributes = params
                }
            }
        } catch (_: Throwable) {}
    }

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
                "secureRead" -> {
                    val key = call.argument<String>("key") ?: ""
                    result.success(if (key.isNotEmpty()) KodaKeystoreVault.read(applicationContext, key) else null)
                }
                "secureWrite" -> {
                    val key = call.argument<String>("key") ?: ""
                    val value = call.argument<String>("value") ?: ""
                    result.success(if (key.isNotEmpty()) KodaKeystoreVault.write(applicationContext, key, value) else false)
                }
                "secureDelete" -> {
                    val key = call.argument<String>("key") ?: ""
                    if (key.isNotEmpty()) KodaKeystoreVault.delete(applicationContext, key)
                    result.success(null)
                }
                "isOnWifi" -> {
                    val onWifi = try {
                        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                        val net = cm?.activeNetwork
                        val caps = if (net != null) cm.getNetworkCapabilities(net) else null
                        caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
                    } catch (_: Throwable) {
                        false
                    }
                    result.success(onWifi)
                }
                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val subject = call.argument<String>("subject") ?: "KODA Music"
                    if (text.isNotEmpty()) {
                        try {
                            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_SUBJECT, subject)
                                putExtra(Intent.EXTRA_TEXT, text)
                            }
                            startActivity(Intent.createChooser(sendIntent, "Поделиться через"))
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }
                "shareImage" -> {
                    val path = call.argument<String>("path") ?: ""
                    val text = call.argument<String>("text") ?: ""
                    val ok = try {
                        val file = File(path)
                        if (file.exists()) {
                            val uri = FileProvider.getUriForFile(applicationContext, "${applicationContext.packageName}.koda.fileprovider", file)
                            val intent = Intent(Intent.ACTION_SEND).apply {
                                type = "image/png"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                if (text.isNotEmpty()) putExtra(Intent.EXTRA_TEXT, text)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(intent, "Поделиться карточкой KODA"))
                            true
                        } else {
                            false
                        }
                    } catch (_: Throwable) {
                        false
                    }
                    result.success(ok)
                }
                "recordAudioSnippet" -> {
                    val durationMs = (call.argument<Int>("durationMs") ?: 6500).coerceIn(2500, 9000)
                    recordSnippetForRecognition(durationMs, result)
                }
                "cancelAudioRecording" -> {
                    cancelActiveMediaRecording()
                    result.success(true)
                }
                "startVoiceRecord" -> {
                    startVoiceNoteRecording(result)
                }
                "stopVoiceRecord" -> {
                    val discard = call.argument<Boolean>("discard") ?: false
                    stopVoiceNoteRecording(discard, result)
                }
                "transcribeVoice" -> {
                    result.success(mapOf("unsupported" to true))
                }
                "updateWidget" -> {
                    val title = call.argument<String>("title") ?: "Моя волна"
                    val artist = call.argument<String>("artist") ?: "KODA Music"
                    val cover = call.argument<String>("cover") ?: ""
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                    @Suppress("UNCHECKED_CAST")
                    val recent = call.argument<List<Map<String, Any>>>("recent") ?: emptyList()
                    val recentCovers = recent.take(4).map { (it["cover"] as? String) ?: "" }
                    KodaWidgetProvider.saveAndUpdate(applicationContext, title, artist, cover, isPlaying, recentCovers)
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
        val data = intent?.data
        if (data != null && data.scheme?.lowercase() == "koda") {
            val host = data.host?.lowercase() ?: ""
            if (host == "auth") {
                val token = data.getQueryParameter("token") ?: ""
                if (token.isNotEmpty()) {
                    val linked = data.getQueryParameter("linked") ?: ""
                    val prefix = if (linked.isNotEmpty()) "auth_linked:" else "auth_token:"
                    dispatchWidgetOrShortcutAction("$prefix$token")
                    return
                }
            }
            if (host == "profile" || host == "track" || host == "playlist" || host == "likes") {
                dispatchWidgetOrShortcutAction("deep_link:${data.toString()}")
                return
            }
            if (host.isNotEmpty()) {
                dispatchWidgetOrShortcutAction(host)
                return
            }
        }
        val act = intent?.getStringExtra("koda_action") ?: return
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
                    val roomMb = (-2200 + (norm * 1900)).toInt().coerceIn(-2800, -200).toShort()
                    val reverbMb = (-1500 + (norm * 2100)).toInt().coerceIn(-1800, 800).toShort()
                    val decayMs = (800 + (norm * 3200)).toInt().coerceIn(600, 4400)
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

    private var pendingRecordResult: MethodChannel.Result? = null
    private var pendingRecordDurationMs: Int = 6500
    private var activeMediaRecorder: MediaRecorder? = null
    private var activeRecordHandler: Handler? = null
    private var activeRecordRunnable: Runnable? = null
    private var activeRecordCb: MethodChannel.Result? = null
    private var voiceRecorder: MediaRecorder? = null
    private var voiceStartMs: Long = 0L
    private var pendingVoiceStartResult: MethodChannel.Result? = null

    @Suppress("DEPRECATION")
    private fun startVoiceNoteRecording(result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            pendingVoiceStartResult = result
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), 4402)
            return
        }
        try {
            cancelActiveMediaRecording()
            try { voiceRecorder?.stop() } catch (_: Throwable) {}
            try { voiceRecorder?.release() } catch (_: Throwable) {}
            voiceRecorder = null
            val outFile = File(cacheDir, "koda_voice.m4a")
            if (outFile.exists()) outFile.delete()
            val rec = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) MediaRecorder(applicationContext) else MediaRecorder()
            rec.setAudioSource(MediaRecorder.AudioSource.MIC)
            rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            rec.setAudioSamplingRate(44100)
            rec.setAudioEncodingBitRate(64000)
            rec.setOutputFile(outFile.absolutePath)
            rec.prepare()
            rec.start()
            voiceRecorder = rec
            voiceStartMs = System.currentTimeMillis()
            result.success(mapOf("ok" to true))
        } catch (_: Throwable) {
            result.success(mapOf("ok" to false, "error" to "Не удалось запустить запись голоса"))
        }
    }

    private fun stopVoiceNoteRecording(discard: Boolean, result: MethodChannel.Result) {
        val elapsedSec = if (voiceStartMs > 0L) ((System.currentTimeMillis() - voiceStartMs) / 1000L).toInt().coerceAtLeast(1) else 1
        voiceStartMs = 0L
        try { voiceRecorder?.stop() } catch (_: Throwable) {}
        try { voiceRecorder?.release() } catch (_: Throwable) {}
        voiceRecorder = null
        val outFile = File(cacheDir, "koda_voice.m4a")
        if (discard) {
            try { outFile.delete() } catch (_: Throwable) {}
            result.success(mapOf("cancelled" to true))
            return
        }
        try {
            val bytes = outFile.readBytes()
            outFile.delete()
            if (bytes.isNotEmpty()) {
                result.success(mapOf("base64" to Base64.encodeToString(bytes, Base64.NO_WRAP), "durationSec" to elapsedSec))
            } else {
                result.success(mapOf("error" to "Пустая голосовая запись"))
            }
        } catch (_: Throwable) {
            result.success(mapOf("error" to "Не удалось прочитать голосовое сообщение"))
        }
    }

    private fun cancelActiveMediaRecording() {
        activeRecordRunnable?.let { activeRecordHandler?.removeCallbacks(it) }
        activeRecordRunnable = null
        try {
            activeMediaRecorder?.stop()
        } catch (_: Throwable) {}
        try {
            activeMediaRecorder?.release()
        } catch (_: Throwable) {}
        activeMediaRecorder = null
        val cb = activeRecordCb
        activeRecordCb = null
        if (cb != null) {
            cb.success(mapOf("cancelled" to true))
        }
    }

    private fun recordSnippetForRecognition(durationMs: Int, result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            pendingRecordResult = result
            pendingRecordDurationMs = durationMs
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), 4401)
            return
        }
        startActualMediaRecording(durationMs, result)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 4402) {
            val cb = pendingVoiceStartResult
            pendingVoiceStartResult = null
            if (cb != null) {
                if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                    startVoiceNoteRecording(cb)
                } else {
                    cb.success(mapOf("ok" to false, "error" to "Разрешите доступ к микрофону для голосовых сообщений"))
                }
            }
        }
        if (requestCode == 4401) {
            val cb = pendingRecordResult
            pendingRecordResult = null
            if (cb != null) {
                if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                    startActualMediaRecording(pendingRecordDurationMs, cb)
                } else {
                    cb.success(mapOf("error" to "Разрешите доступ к микрофону для распознавания треков"))
                }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun startActualMediaRecording(durationMs: Int, result: MethodChannel.Result) {
        val outFile = File(cacheDir, "koda_rec.m4a")
        try {
            if (outFile.exists()) outFile.delete()
            val rec = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(applicationContext)
            } else {
                MediaRecorder()
            }
            cancelActiveMediaRecording()
            rec.setAudioSource(MediaRecorder.AudioSource.MIC)
            rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            rec.setAudioSamplingRate(44100)
            rec.setAudioEncodingBitRate(96000)
            rec.setOutputFile(outFile.absolutePath)
            rec.prepare()
            rec.start()
            activeMediaRecorder = rec
            activeRecordCb = result
            val h = Handler(Looper.getMainLooper())
            val run = Runnable {
                if (activeMediaRecorder !== rec) return@Runnable
                activeMediaRecorder = null
                activeRecordRunnable = null
                val cb = activeRecordCb
                activeRecordCb = null
                try {
                    rec.stop()
                } catch (_: Throwable) {}
                try {
                    rec.release()
                } catch (_: Throwable) {}
                try {
                    val bytes = outFile.readBytes()
                    outFile.delete()
                    if (bytes.isNotEmpty()) {
                        cb?.success(mapOf("base64" to Base64.encodeToString(bytes, Base64.NO_WRAP)))
                    } else {
                        cb?.success(mapOf("error" to "Пустая запись с микрофона"))
                    }
                } catch (_: Throwable) {
                    cb?.success(mapOf("error" to "Не удалось прочитать запись"))
                }
            }
            activeRecordHandler = h
            activeRecordRunnable = run
            h.postDelayed(run, durationMs.toLong())
        } catch (_: Throwable) {
            result.success(mapOf("error" to "Не удалось запустить запись с микрофона"))
        }
    }

    override fun onDestroy() {
        cancelActiveMediaRecording()
        try { voiceRecorder?.stop() } catch (_: Throwable) {}
        try { voiceRecorder?.release() } catch (_: Throwable) {}
        voiceRecorder = null
        systemChannel = null
        releaseFx()
        super.onDestroy()
    }
}

class KodaFileProvider : FileProvider()

private object KodaKeystoreVault {
    private const val PREFS_NAME = "koda_secure_vault"
    private const val KEY_ALIAS = "koda_master_aes_v1"
    private const val ANDROID_KEYSTORE = "AndroidKeyStore"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"

    private fun getOrCreateKey(): SecretKey {
        val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        val existing = ks.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing
        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        gen.init(spec)
        return gen.generateKey()
    }

    fun write(ctx: Context, key: String, value: String): Boolean {
        return try {
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
            val iv = Base64.encodeToString(cipher.iv, Base64.NO_WRAP)
            val enc = Base64.encodeToString(cipher.doFinal(value.toByteArray(Charsets.UTF_8)), Base64.NO_WRAP)
            ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(key, "$iv:$enc")
                .apply()
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun read(ctx: Context, key: String): String? {
        return try {
            val raw = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).getString(key, null) ?: return null
            val parts = raw.split(":")
            if (parts.size != 2) return null
            val iv = Base64.decode(parts[0], Base64.NO_WRAP)
            val data = Base64.decode(parts[1], Base64.NO_WRAP)
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, iv))
            String(cipher.doFinal(data), Charsets.UTF_8)
        } catch (_: Throwable) {
            null
        }
    }

    fun delete(ctx: Context, key: String) {
        try {
            ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().remove(key).apply()
        } catch (_: Throwable) {}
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
import java.io.File
import java.io.FileOutputStream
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

        fun saveAndUpdate(
            context: Context,
            title: String,
            artist: String,
            coverUrl: String,
            isPlaying: Boolean,
            recentCovers: List<String> = emptyList()
        ) {
            val sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val prevMain = sp.getString("cover", "") ?: ""
            val ed = sp.edit()
                .putString("title", title)
                .putString("artist", artist)
                .putString("cover", coverUrl)
                .putBoolean("isPlaying", isPlaying)
            for (i in 0 until 4) {
                if (i < recentCovers.size) {
                    ed.putString("recent_cover_$i", recentCovers[i])
                }
            }
            ed.apply()

            refreshAllWidgets(context)

            executor.execute {
                var changed = false
                val mainFile = File(context.filesDir, "koda_widget_cover.png")
                if (coverUrl.startsWith("http") && (coverUrl != prevMain || !mainFile.exists())) {
                    if (downloadRoundedToFile(coverUrl, mainFile, 220, 34f)) {
                        changed = true
                    }
                }
                for (i in 0 until minOf(4, recentCovers.size)) {
                    val rc = recentCovers[i]
                    val rf = File(context.filesDir, "koda_recent_$i.png")
                    val cachedUrl = sp.getString("recent_dl_$i", "") ?: ""
                    if (rc.startsWith("http") && (rc != cachedUrl || !rf.exists())) {
                        if (downloadRoundedToFile(rc, rf, 180, 28f)) {
                            sp.edit().putString("recent_dl_$i", rc).apply()
                            changed = true
                        }
                    }
                }
                if (changed) {
                    refreshAllWidgets(context)
                }
            }
        }

        fun refreshAllWidgets(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val title = sp.getString("title", "Моя волна") ?: "Моя волна"
            val artist = sp.getString("artist", "KODA Music") ?: "KODA Music"
            val isPlaying = sp.getBoolean("isPlaying", false)

            // 1. Update 4x1 Player Bar widgets
            val barIds = mgr.getAppWidgetIds(ComponentName(context, KodaWidgetProvider::class.java))
            if (barIds.isNotEmpty()) {
                val views = buildBarViews(context, title, artist, isPlaying)
                for (id in barIds) mgr.updateAppWidget(id, views)
            }

            // 2. Update 2x2 Continue Square widgets (Yandex Music style!)
            val contIds = mgr.getAppWidgetIds(ComponentName(context, KodaContinueWidgetProvider::class.java))
            if (contIds.isNotEmpty()) {
                val views = buildContinueViews(context, title, artist)
                for (id in contIds) mgr.updateAppWidget(id, views)
            }

            // 3. Update 4x2 Recent 4-Cover Shelf widgets (Yandex Music style!)
            val recIds = mgr.getAppWidgetIds(ComponentName(context, KodaRecentWidgetProvider::class.java))
            if (recIds.isNotEmpty()) {
                val views = buildRecentViews(context)
                for (id in recIds) mgr.updateAppWidget(id, views)
            }
        }

        private fun loadDiskBitmap(context: Context, name: String): Bitmap? {
            val f = File(context.filesDir, name)
            if (!f.exists()) return null
            return try { BitmapFactory.decodeFile(f.absolutePath) } catch (_: Throwable) { null }
        }

        private fun activityPi(context: Context, action: String, code: Int): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                putExtra("koda_action", action)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(
                context, code, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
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

        private fun buildBarViews(context: Context, title: String, artist: String, isPlaying: Boolean): RemoteViews {
            val res = context.resources
            val pkg = context.packageName
            val views = RemoteViews(pkg, res.getIdentifier("koda_widget", "layout", pkg))

            views.setTextViewText(res.getIdentifier("koda_w_title", "id", pkg), title)
            views.setTextViewText(res.getIdentifier("koda_w_artist", "id", pkg), artist)

            val playIconName = if (isPlaying) "ic_w_pause" else "ic_w_play"
            views.setImageViewResource(res.getIdentifier("koda_w_play", "id", pkg), res.getIdentifier(playIconName, "drawable", pkg))

            val coverId = res.getIdentifier("koda_w_cover", "id", pkg)
            val bmp = loadDiskBitmap(context, "koda_widget_cover.png")
            if (bmp != null) {
                views.setImageViewBitmap(coverId, bmp)
            } else {
                views.setImageViewResource(coverId, res.getIdentifier("ic_w_cover_placeholder", "drawable", pkg))
            }

            views.setOnClickPendingIntent(res.getIdentifier("koda_w_root", "id", pkg), activityPi(context, "open_player", 10))
            views.setOnClickPendingIntent(res.getIdentifier("koda_w_prev", "id", pkg), broadcastPi(context, ACTION_PREV, 11))
            views.setOnClickPendingIntent(res.getIdentifier("koda_w_play", "id", pkg), broadcastPi(context, ACTION_TOGGLE, 12))
            views.setOnClickPendingIntent(res.getIdentifier("koda_w_next", "id", pkg), broadcastPi(context, ACTION_NEXT, 13))
            return views
        }

        private fun buildContinueViews(context: Context, title: String, artist: String): RemoteViews {
            val res = context.resources
            val pkg = context.packageName
            val views = RemoteViews(pkg, res.getIdentifier("koda_widget_continue", "layout", pkg))

            views.setTextViewText(res.getIdentifier("koda_wc_title", "id", pkg), title)
            views.setTextViewText(res.getIdentifier("koda_wc_artist", "id", pkg), artist)

            val coverId = res.getIdentifier("koda_wc_cover", "id", pkg)
            val bmp = loadDiskBitmap(context, "koda_widget_cover.png")
            if (bmp != null) {
                views.setImageViewBitmap(coverId, bmp)
            } else {
                views.setImageViewResource(coverId, res.getIdentifier("ic_w_cover_placeholder", "drawable", pkg))
            }

            views.setOnClickPendingIntent(res.getIdentifier("koda_wc_root", "id", pkg), activityPi(context, "open_player", 20))
            return views
        }

        private fun buildRecentViews(context: Context): RemoteViews {
            val res = context.resources
            val pkg = context.packageName
            val views = RemoteViews(pkg, res.getIdentifier("koda_widget_recent", "layout", pkg))
            val placeholder = res.getIdentifier("ic_w_cover_placeholder", "drawable", pkg)
            val mainBmp = loadDiskBitmap(context, "koda_widget_cover.png")

            for (i in 0 until 4) {
                val imgId = res.getIdentifier("koda_wr_c$i", "id", pkg)
                val bmp = loadDiskBitmap(context, "koda_recent_$i.png") ?: (if (i == 0) mainBmp else null)
                if (bmp != null) {
                    views.setImageViewBitmap(imgId, bmp)
                } else {
                    views.setImageViewResource(imgId, placeholder)
                }
                views.setOnClickPendingIntent(imgId, activityPi(context, "recent_$i", 30 + i))
            }
            views.setOnClickPendingIntent(res.getIdentifier("koda_wr_root", "id", pkg), activityPi(context, "open_player", 35))
            return views
        }

        private fun downloadRoundedToFile(urlStr: String, dst: File, sizePx: Int, radiusPx: Float): Boolean {
            return try {
                var currentUrl = urlStr
                var conn: HttpURLConnection? = null
                for (hops in 0 until 5) {
                    val c = (URL(currentUrl).openConnection() as HttpURLConnection).apply {
                        connectTimeout = 6000
                        readTimeout = 6000
                        instanceFollowRedirects = true
                        setRequestProperty("User-Agent", "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/131.0.0.0 Mobile Safari/537.36")
                        setRequestProperty("Accept", "image/avif,image/webp,image/apng,image/*,*/*;q=0.8")
                    }
                    val code = c.responseCode
                    if (code in 300..308) {
                        val loc = c.getHeaderField("Location")
                        c.disconnect()
                        if (loc.isNullOrEmpty()) return false
                        currentUrl = URL(URL(currentUrl), loc).toString()
                    } else {
                        conn = c
                        break
                    }
                }
                val finalConn = conn ?: return false
                val raw = finalConn.inputStream.use { BitmapFactory.decodeStream(it) } ?: return false
                finalConn.disconnect()

                val minSide = minOf(raw.width, raw.height)
                val xOff = (raw.width - minSide) / 2
                val yOff = (raw.height - minSide) / 2
                val cropped = Bitmap.createBitmap(raw, xOff, yOff, minSide, minSide)
                val scaled = Bitmap.createScaledBitmap(cropped, sizePx, sizePx, true)
                val out = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(out)
                val paint = Paint(Paint.ANTI_ALIAS_FLAG)
                val rect = Rect(0, 0, sizePx, sizePx)
                canvas.drawRoundRect(RectF(rect), radiusPx, radiusPx, paint)
                paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
                canvas.drawBitmap(scaled, rect, rect, paint)

                val tmp = File(dst.parentFile, "${dst.name}.tmp")
                FileOutputStream(tmp).use { out.compress(Bitmap.CompressFormat.PNG, 92, it) }
                tmp.renameTo(dst)
                true
            } catch (_: Throwable) {
                false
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

class KodaContinueWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        KodaWidgetProvider.refreshAllWidgets(context)
    }
}

class KodaRecentWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        KodaWidgetProvider.refreshAllWidgets(context)
    }
}
"""
    with open(os.path.join(new_pkg_dir, "KodaWidgetProvider.kt"), "w", encoding="utf-8") as f:
        f.write(widget_kt)
    print("Created MainActivity (120Hz unlock + DSP) & 3 Android Widgets (Continue 2x2, Recent 4x2, Player 4x1)")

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
        '    <string name="koda_widget_label">KODA Плеер (4×1)</string>\n'
        '    <string name="koda_widget_continue_label">KODA Продолжить (2×2)</string>\n'
        '    <string name="koda_widget_recent_label">KODA Недавно играло (4×2)</string>\n'
        '</resources>\n'
    )

    # 4 Sleek Dark-Circle Vector Icons for Android Long-Press Shortcuts (ZERO giant K logos!)
    shortcut_vectors = {
        "ic_sc_wave.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="48dp" android:height="48dp" android:viewportWidth="48" android:viewportHeight="48">\n'
            '    <path android:fillColor="#FF1C1D22" android:pathData="M24,24m-22,0a22,22 0,1 1,44 0a22,22 0,1 1,-44 0" />\n'
            '    <path android:fillColor="#FFFFFFFF" android:pathData="M19,15.5L34.5,24L19,32.5Z" />\n'
            '</vector>\n'
        ),
        "ic_sc_downloads.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="48dp" android:height="48dp" android:viewportWidth="48" android:viewportHeight="48">\n'
            '    <path android:fillColor="#FF1C1D22" android:pathData="M24,24m-22,0a22,22 0,1 1,44 0a22,22 0,1 1,-44 0" />\n'
            '    <path android:fillColor="#00000000" android:strokeColor="#FFFFFFFF" android:strokeWidth="2.8" android:strokeLineCap="round" android:strokeLineJoin="round" android:pathData="M24,14V28M18,23L24,29L30,23M16,33H32" />\n'
            '</vector>\n'
        ),
        "ic_sc_search.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="48dp" android:height="48dp" android:viewportWidth="48" android:viewportHeight="48">\n'
            '    <path android:fillColor="#FF1C1D22" android:pathData="M24,24m-22,0a22,22 0,1 1,44 0a22,22 0,1 1,-44 0" />\n'
            '    <path android:fillColor="#00000000" android:strokeColor="#FFFFFFFF" android:strokeWidth="2.8" android:strokeLineCap="round" android:pathData="M22.5,22.5m-7,0a7,7 0,1 1,14 0a7,7 0,1 1,-14 0M28,28L33.5,33.5" />\n'
            '</vector>\n'
        ),
        "ic_sc_likes.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="48dp" android:height="48dp" android:viewportWidth="48" android:viewportHeight="48">\n'
            '    <path android:fillColor="#FF1C1D22" android:pathData="M24,24m-22,0a22,22 0,1 1,44 0a22,22 0,1 1,-44 0" />\n'
            '    <path android:fillColor="#FFFFFFFF" android:pathData="M24,33.5C24,33.5 14.5,27.5 14.5,20.8C14.5,17.5 17.1,15 20.1,15C21.9,15 23.3,15.9 24,17.2C24.7,15.9 26.1,15 27.9,15C30.9,15 33.5,17.5 33.5,20.8C33.5,27.5 24,33.5 24,33.5Z" />\n'
            '</vector>\n'
        ),
        "ic_w_prev.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">\n'
            '    <path android:fillColor="#E6FFFFFF" android:pathData="M6,6h2v12H6V6zM9.5,12l8.5,6V6L9.5,12z" />\n'
            '</vector>\n'
        ),
        "ic_w_next.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">\n'
            '    <path android:fillColor="#E6FFFFFF" android:pathData="M16,6h2v12h-2V6zM6,18l8.5,-6L6,6v12z" />\n'
            '</vector>\n'
        ),
        "ic_w_play.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">\n'
            '    <path android:fillColor="#FF0A0B0E" android:pathData="M8,5.14v14l11,-7L8,5.14z" />\n'
            '</vector>\n'
        ),
        "ic_w_pause.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">\n'
            '    <path android:fillColor="#FF0A0B0E" android:pathData="M7,5h4v14H7V5zM13,5h4v14h-4V5z" />\n'
            '</vector>\n'
        ),
        "ic_w_cover_placeholder.xml": (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="96dp" android:height="96dp" android:viewportWidth="96" android:viewportHeight="96">\n'
            '    <path android:fillColor="#FF1F2128" android:pathData="M18,0H78A18,18 0,0 1,96 18V78A18,18 0,0 1,78 96H18A18,18 0,0 1,0 78V18A18,18 0,0 1,18 0Z" />\n'
            '    <path android:fillColor="#66FFFFFF" android:pathData="M56,30V54.5A6.5,6.5 0,1 1,52 48.5V36L38,39V58.5A6.5,6.5 0,1 1,34 52.5V34L56,30Z" />\n'
            '</vector>\n'
        ),
    }
    for fname, content in shortcut_vectors.items():
        open(os.path.join(res_root, "drawable", fname), "w", encoding="utf-8").write(content)

    open(os.path.join(res_root, "xml", "shortcuts.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shortcuts xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <shortcut android:shortcutId="wave" android:enabled="true" android:icon="@drawable/ic_sc_wave" android:shortcutShortLabel="@string/koda_sc_wave">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://wave" />\n'
        '    </shortcut>\n'
        '    <shortcut android:shortcutId="downloads" android:enabled="true" android:icon="@drawable/ic_sc_downloads" android:shortcutShortLabel="@string/koda_sc_downloads">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://downloads" />\n'
        '    </shortcut>\n'
        '    <shortcut android:shortcutId="search" android:enabled="true" android:icon="@drawable/ic_sc_search" android:shortcutShortLabel="@string/koda_sc_search">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://search" />\n'
        '    </shortcut>\n'
        '    <shortcut android:shortcutId="likes" android:enabled="true" android:icon="@drawable/ic_sc_likes" android:shortcutShortLabel="@string/koda_sc_likes">\n'
        '        <intent android:action="android.intent.action.VIEW" android:targetPackage="com.koda.player" android:targetClass="com.koda.player.MainActivity" android:data="koda://likes" />\n'
        '    </shortcut>\n'
        '</shortcuts>\n'
    )

    open(os.path.join(res_root, "drawable", "koda_widget_bg.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">\n'
        '    <gradient android:angle="315" android:startColor="#F21B1C22" android:endColor="#F2101116" />\n'
        '    <corners android:radius="26dp" />\n'
        '    <stroke android:width="1dp" android:color="#22FFFFFF" />\n'
        '</shape>\n'
    )

    open(os.path.join(res_root, "drawable", "koda_widget_btn_bg.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="oval">\n'
        '    <solid android:color="#FFFFFFFF" />\n'
        '</shape>\n'
    )

    # Widget Layout 1: Sleek 4x1 Player Bar with crisp Vector Drawables
    open(os.path.join(res_root, "layout", "koda_widget.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:id="@+id/koda_w_root"\n'
        '    android:layout_width="match_parent"\n'
        '    android:layout_height="match_parent"\n'
        '    android:background="@drawable/koda_widget_bg"\n'
        '    android:gravity="center_vertical"\n'
        '    android:orientation="horizontal"\n'
        '    android:paddingStart="12dp"\n'
        '    android:paddingEnd="14dp"\n'
        '    android:paddingTop="10dp"\n'
        '    android:paddingBottom="10dp">\n'
        '    <ImageView\n'
        '        android:id="@+id/koda_w_cover"\n'
        '        android:layout_width="54dp"\n'
        '        android:layout_height="54dp"\n'
        '        android:scaleType="centerCrop"\n'
        '        android:src="@drawable/ic_w_cover_placeholder" />\n'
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
        '            android:textColor="#A6EBEBF5"\n'
        '            android:textSize="12.5sp" />\n'
        '    </LinearLayout>\n'
        '    <ImageView\n'
        '        android:id="@+id/koda_w_prev"\n'
        '        android:layout_width="32dp"\n'
        '        android:layout_height="32dp"\n'
        '        android:padding="5dp"\n'
        '        android:src="@drawable/ic_w_prev" />\n'
        '    <ImageView\n'
        '        android:id="@+id/koda_w_play"\n'
        '        android:layout_width="40dp"\n'
        '        android:layout_height="40dp"\n'
        '        android:layout_marginStart="6dp"\n'
        '        android:layout_marginEnd="6dp"\n'
        '        android:background="@drawable/koda_widget_btn_bg"\n'
        '        android:padding="9dp"\n'
        '        android:src="@drawable/ic_w_play" />\n'
        '    <ImageView\n'
        '        android:id="@+id/koda_w_next"\n'
        '        android:layout_width="32dp"\n'
        '        android:layout_height="32dp"\n'
        '        android:padding="5dp"\n'
        '        android:src="@drawable/ic_w_next" />\n'
        '</LinearLayout>\n'
    )

    # Widget Layout 2: 2x2 Square «Продолжить слушать» (EXACT Yandex Music aesthetic!)
    open(os.path.join(res_root, "layout", "koda_widget_continue.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:id="@+id/koda_wc_root"\n'
        '    android:layout_width="match_parent"\n'
        '    android:layout_height="match_parent"\n'
        '    android:background="@drawable/koda_widget_bg"\n'
        '    android:orientation="vertical"\n'
        '    android:padding="14dp">\n'
        '    <LinearLayout\n'
        '        android:layout_width="match_parent"\n'
        '        android:layout_height="0dp"\n'
        '        android:layout_weight="1"\n'
        '        android:orientation="horizontal">\n'
        '        <ImageView\n'
        '            android:id="@+id/koda_wc_cover"\n'
        '            android:layout_width="86dp"\n'
        '            android:layout_height="86dp"\n'
        '            android:scaleType="centerCrop"\n'
        '            android:src="@drawable/ic_w_cover_placeholder" />\n'
        '        <TextView\n'
        '            android:layout_width="0dp"\n'
        '            android:layout_height="wrap_content"\n'
        '            android:layout_weight="1"\n'
        '            android:gravity="end|top"\n'
        '            android:text="K"\n'
        '            android:textColor="#E6FFFFFF"\n'
        '            android:textSize="16sp"\n'
        '            android:textStyle="bold" />\n'
        '    </LinearLayout>\n'
        '    <TextView\n'
        '        android:id="@+id/koda_wc_title"\n'
        '        android:layout_width="match_parent"\n'
        '        android:layout_height="wrap_content"\n'
        '        android:layout_marginTop="8dp"\n'
        '        android:ellipsize="end"\n'
        '        android:maxLines="1"\n'
        '        android:text="Моя волна"\n'
        '        android:textColor="#FFFFFFFF"\n'
        '        android:textSize="15.5sp"\n'
        '        android:textStyle="bold" />\n'
        '    <TextView\n'
        '        android:id="@+id/koda_wc_artist"\n'
        '        android:layout_width="match_parent"\n'
        '        android:layout_height="wrap_content"\n'
        '        android:layout_marginTop="1dp"\n'
        '        android:ellipsize="end"\n'
        '        android:maxLines="1"\n'
        '        android:text="KODA Music"\n'
        '        android:textColor="#99EBEBF5"\n'
        '        android:textSize="13sp" />\n'
        '</LinearLayout>\n'
    )

    # Widget Layout 3: 4x2 Wide «Вы недавно слушали» (EXACT Yandex Music 4-cover shelf!)
    open(os.path.join(res_root, "layout", "koda_widget_recent.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:id="@+id/koda_wr_root"\n'
        '    android:layout_width="match_parent"\n'
        '    android:layout_height="match_parent"\n'
        '    android:background="@drawable/koda_widget_bg"\n'
        '    android:orientation="vertical"\n'
        '    android:padding="14dp">\n'
        '    <LinearLayout\n'
        '        android:layout_width="match_parent"\n'
        '        android:layout_height="wrap_content"\n'
        '        android:gravity="center_vertical"\n'
        '        android:orientation="horizontal">\n'
        '        <TextView\n'
        '            android:layout_width="0dp"\n'
        '            android:layout_height="wrap_content"\n'
        '            android:layout_weight="1"\n'
        '            android:text="Вы недавно слушали"\n'
        '            android:textColor="#E6FFFFFF"\n'
        '            android:textSize="14sp"\n'
        '            android:textStyle="bold" />\n'
        '        <TextView\n'
        '            android:layout_width="wrap_content"\n'
        '            android:layout_height="wrap_content"\n'
        '            android:text="K"\n'
        '            android:textColor="#E6FFFFFF"\n'
        '            android:textSize="15sp"\n'
        '            android:textStyle="bold" />\n'
        '    </LinearLayout>\n'
        '    <LinearLayout\n'
        '        android:layout_width="match_parent"\n'
        '        android:layout_height="0dp"\n'
        '        android:layout_weight="1"\n'
        '        android:layout_marginTop="10dp"\n'
        '        android:gravity="center_vertical"\n'
        '        android:orientation="horizontal">\n'
        '        <ImageView android:id="@+id/koda_wr_c0" android:layout_width="0dp" android:layout_height="68dp" android:layout_weight="1" android:layout_marginEnd="8dp" android:scaleType="centerCrop" android:src="@drawable/ic_w_cover_placeholder" />\n'
        '        <ImageView android:id="@+id/koda_wr_c1" android:layout_width="0dp" android:layout_height="68dp" android:layout_weight="1" android:layout_marginEnd="8dp" android:scaleType="centerCrop" android:src="@drawable/ic_w_cover_placeholder" />\n'
        '        <ImageView android:id="@+id/koda_wr_c2" android:layout_width="0dp" android:layout_height="68dp" android:layout_weight="1" android:layout_marginEnd="8dp" android:scaleType="centerCrop" android:src="@drawable/ic_w_cover_placeholder" />\n'
        '        <ImageView android:id="@+id/koda_wr_c3" android:layout_width="0dp" android:layout_height="68dp" android:layout_weight="1" android:scaleType="centerCrop" android:src="@drawable/ic_w_cover_placeholder" />\n'
        '    </LinearLayout>\n'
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
    open(os.path.join(res_root, "xml", "koda_widget_continue_info.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:initialLayout="@layout/koda_widget_continue"\n'
        '    android:minWidth="140dp"\n'
        '    android:minHeight="140dp"\n'
        '    android:resizeMode="horizontal|vertical"\n'
        '    android:targetCellWidth="2"\n'
        '    android:targetCellHeight="2"\n'
        '    android:updatePeriodMillis="0"\n'
        '    android:widgetCategory="home_screen" />\n'
    )
    open(os.path.join(res_root, "xml", "koda_widget_recent_info.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:initialLayout="@layout/koda_widget_recent"\n'
        '    android:minWidth="250dp"\n'
        '    android:minHeight="110dp"\n'
        '    android:resizeMode="horizontal"\n'
        '    android:targetCellWidth="4"\n'
        '    android:targetCellHeight="2"\n'
        '    android:updatePeriodMillis="0"\n'
        '    android:widgetCategory="home_screen" />\n'
    )
    print("Created 9 crisp Vector Drawables + 3 Yandex-style Android Widget layouts & providers")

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
        "android.permission.RECORD_AUDIO",
    ]
    perm_block = "\n".join(
        f'    <uses-permission android:name="{p}" />' for p in perms if p not in m
    )
    if perm_block:
        m = m.replace("<application", perm_block + "\n    <application", 1)

    os.makedirs(os.path.join(res_root, "xml"), exist_ok=True)
    open(os.path.join(res_root, "xml", "koda_file_paths.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<paths>\n'
        '    <cache-path name="koda_cache" path="." />\n'
        '    <external-cache-path name="koda_ext_cache" path="." />\n'
        '</paths>\n'
    )
    open(os.path.join(res_root, "xml", "network_security_config.xml"), "w", encoding="utf-8").write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<network-security-config>\n'
        '    <base-config cleartextTrafficPermitted="false">\n'
        '        <trust-anchors>\n'
        '            <certificates src="system" />\n'
        '        </trust-anchors>\n'
        '    </base-config>\n'
        '    <domain-config cleartextTrafficPermitted="true">\n'
        '        <domain includeSubdomains="false">127.0.0.1</domain>\n'
        '        <domain includeSubdomains="false">localhost</domain>\n'
        '    </domain-config>\n'
        '</network-security-config>\n'
    )

    m = re.sub(r'android:label="[^"]*"', 'android:label="KODA Music"', m, count=1)
    if 'android:allowBackup=' in m:
        m = re.sub(r'android:allowBackup="[^"]*"', 'android:allowBackup="false"', m, count=1)
    else:
        m = m.replace("<application", '<application android:allowBackup="false"', 1)
    if 'android:usesCleartextTraffic=' in m:
        m = re.sub(r'android:usesCleartextTraffic="[^"]*"', 'android:usesCleartextTraffic="false"', m, count=1)
    else:
        m = m.replace("<application", '<application android:usesCleartextTraffic="false"', 1)
    if 'android:networkSecurityConfig=' not in m:
        m = m.replace("<application", '<application android:networkSecurityConfig="@xml/network_security_config"', 1)
    if 'android:hardwareAccelerated=' not in m:
        m = m.replace("<application", '<application android:hardwareAccelerated="true"', 1)
    if 'android:largeHeap=' not in m:
        m = m.replace("<application", '<application android:largeHeap="true"', 1)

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
        <provider
            android:name="com.koda.player.KodaFileProvider"
            android:authorities="${applicationId}.koda.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/koda_file_paths" />
        </provider>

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
        <receiver
            android:name="com.koda.player.KodaContinueWidgetProvider"
            android:label="@string/koda_widget_continue_label"
            android:exported="true">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/koda_widget_continue_info" />
        </receiver>
        <receiver
            android:name="com.koda.player.KodaRecentWidgetProvider"
            android:label="@string/koda_widget_recent_label"
            android:exported="true">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/koda_widget_recent_info" />
        </receiver>
"""
    if 'android:name="com.ryanheise.audioservice.AudioService"' not in m:
        m = m.replace("</application>", service_xml + "    </application>", 1)

    open(man_path, "w", encoding="utf-8").write(m)
    print("Patched AndroidManifest.xml (+Shortcuts + 3 Android Widgets)")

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

gp_path = "android/gradle.properties"
if os.path.exists("android"):
    gp = open(gp_path, "r", encoding="utf-8").read() if os.path.exists(gp_path) else "android.useAndroidX=true\n"
    jvm_line = "org.gradle.jvmargs=-Xmx3G -XX:MaxMetaspaceSize=1G -Djava.net.preferIPv4Stack=true -Dorg.gradle.internal.http.connectionTimeout=120000 -Dorg.gradle.internal.http.socketTimeout=120000"
    if re.search(r"^org\.gradle\.jvmargs=", gp, flags=re.M):
        gp = re.sub(r"^org\.gradle\.jvmargs=.*$", jvm_line, gp, count=1, flags=re.M)
    else:
        gp = gp.rstrip() + "\n" + jvm_line + "\n"
    if "systemProp.http.keepAlive=" not in gp:
        gp = gp.rstrip() + "\nsystemProp.http.keepAlive=false\nsystemProp.https.keepAlive=false\n"
    open(gp_path, "w", encoding="utf-8").write(gp)
    print("Patched android/gradle.properties (IPv4 + 120s HTTP timeouts for reliable CI downloads)")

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
