package com.mms.mms

import android.content.ComponentName
import android.content.Intent
import android.app.DownloadManager
import android.app.WallpaperManager
import android.os.Environment
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import android.media.audiofx.Equalizer
import android.media.audiofx.Visualizer
import android.media.audiofx.BassBoost
import android.media.audiofx.Virtualizer
import android.media.audiofx.LoudnessEnhancer
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.Manifest
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sqrt

class MainActivity : FlutterActivity() {
    companion object {
        private const val DOWNLOAD_PREFS = "mms_authorized_downloads"
        private const val DOWNLOAD_ROWS = "rows"
    }

    private val audioChannelName = "com.mms/audio_features"
    private val playbackChannelName = "com.mms/playback"
    private val libraryChannelName = "com.mms/library"
    private var pendingLibraryResult: MethodChannel.Result? = null
    private var pendingVideoLibraryResult: MethodChannel.Result? = null
    private val analyzer = AudioFeatureAnalyzer()
    private var audioOutputEvents: EventChannel.EventSink? = null
    private var audioDeviceCallback: AudioDeviceCallback? = null
    private val audioManager by lazy { getSystemService(AUDIO_SERVICE) as AudioManager }
    private var outputVisualizer: Visualizer? = null
    private var equalizer: Equalizer? = null
    private var environmentBass: BassBoost? = null
    private var environmentVirtualizer: Virtualizer? = null
    private var environmentLoudness: LoudnessEnhancer? = null
    @Volatile private var liveAudioFeatures = mapOf("bass" to 0.0, "mid" to 0.0, "treble" to 0.0, "energy" to 0.0, "beat" to 0.0)
    @Volatile private var latestPlaybackState: Map<String, Any> = emptyMap()
    private var playbackEvents: EventChannel.EventSink? = null
    private var playbackListener: Player.Listener? = null
    private var activePlaybackController: MediaController? = null
    private val mainThreadHandler = Handler(Looper.getMainLooper())
    @Volatile private var lastPlaybackTickMs = 0L
    @Volatile private var lastNotificationRefreshMs = 0L
    private var playbackSubscriptionGeneration: Long = 0L
    private var controllerFuture: ListenableFuture<MediaController>? = null
    @Volatile private var activityDestroyed = false
    private var notificationPermissionRequested = false
    private val pendingPermissionResults = mutableMapOf<Int, MethodChannel.Result>()
    private val permissionWasAskedBefore = mutableMapOf<Int, Boolean>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "analyzePcm" -> {
                        val values = call.argument<List<Double>>("samples")
                        val sampleRate = call.argument<Int>("sampleRate") ?: 44100
                        if (values == null || values.isEmpty()) {
                            result.error("INVALID_AUDIO", "PCM samples are required", null)
                        } else {
                            result.success(analyzer.analyze(values.map { it.toFloat() }.toFloatArray(), sampleRate))
                        }
                    }
                    "reset" -> {
                        analyzer.reset()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }


        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/wallpaper")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getScene" -> {
                        val scene = getSharedPreferences("mms_live_wallpaper", MODE_PRIVATE)
                            .getString("scene", "cosmic") ?: "cosmic"
                        result.success(scene)
                    }
                    "setScene" -> {
                        val scene = call.argument<String>("scene") ?: "cosmic"
                        val allowed = setOf("cosmic", "aurora", "sunset", "ocean", "ember", "mono")
                        if (scene !in allowed) {
                            result.error("INVALID_SCENE", "Unknown wallpaper scene", null)
                        } else {
                            getSharedPreferences("mms_live_wallpaper", MODE_PRIVATE)
                                .edit().putString("scene", scene).apply()
                            result.success(true)
                        }
                    }
                    "openPicker", "openSystemPreview" -> {
                        try {
                            val intent = Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).apply {
                                putExtra(WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                                    ComponentName(this@MainActivity, MmsLiveWallpaperService::class.java))
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("WALLPAPER_PREVIEW_FAILED",
                                error.message ?: "Could not open wallpaper preview", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/audio_output")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getStatus" -> result.success(currentAudioOutputStatus())
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/audio_output_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    audioOutputEvents = events
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && audioDeviceCallback == null) {
                        audioDeviceCallback = object : AudioDeviceCallback() {
                            override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
                                audioOutputEvents?.success(currentAudioOutputStatus())
                            }
                            override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
                                audioOutputEvents?.success(currentAudioOutputStatus())
                            }
                        }.also { audioManager.registerAudioDeviceCallback(it, mainThreadHandler) }
                    }
                    audioOutputEvents?.success(currentAudioOutputStatus())
                }
                override fun onCancel(arguments: Any?) {
                    audioOutputEvents = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/equalizer")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "initialize" -> {
                            val sessionId = call.argument<Int>("audioSessionId") ?: 0
                            if (sessionId <= 0) {
                                result.error("NO_AUDIO_SESSION", "Start Mms playback before enabling the equalizer", null)
                            } else {
                                equalizer?.release()
                                equalizer = Equalizer(0, sessionId).apply { enabled = true }
                                val eq = equalizer!!
                                val range = eq.bandLevelRange
                                result.success(mapOf(
                                    "bands" to eq.numberOfBands.toInt(),
                                    "minLevel" to range[0].toInt(),
                                    "maxLevel" to range[1].toInt(),
                                    "centerFrequencies" to (0 until eq.numberOfBands).map { eq.getCenterFreq(it.toShort()).toInt() }
                                ))
                            }
                        }
                        "setBands" -> {
                            val levels = call.argument<List<Int>>("levels") ?: emptyList()
                            val eq = equalizer ?: throw IllegalStateException("Equalizer is not initialized")
                            val range = eq.bandLevelRange
                            val count = eq.numberOfBands.toInt()
                            if (levels.size != 10) throw IllegalArgumentException("Exactly 10 EQ values are required")
                            // Map the ten UI controls to the phone's actual hardware
                            // band centre frequencies. Evenly spacing array indices is
                            // incorrect: Android devices commonly expose 5, 7 or 9 bands.
                            val uiFrequenciesHz = intArrayOf(31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)
                            for (band in 0 until count) {
                                val hardwareFrequencyHz = eq.getCenterFreq(band.toShort()).toDouble() / 1000.0
                                val nearestUiIndex = uiFrequenciesHz.indices.minByOrNull { index ->
                                    kotlin.math.abs(kotlin.math.ln(hardwareFrequencyHz) - kotlin.math.ln(uiFrequenciesHz[index].toDouble()))
                                } ?: 0
                                val level = levels[nearestUiIndex].coerceIn(range[0].toInt(), range[1].toInt())
                                eq.setBandLevel(band.toShort(), level.toShort())
                            }
                            result.success(null)
                        }
                        "setEnabled" -> {
                            val enabled = call.argument<Boolean>("enabled") ?: false
                            equalizer?.enabled = enabled
                            result.success(null)
                        }
                        "release" -> {
                            equalizer?.release()
                            equalizer = null
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("EQUALIZER", error.message ?: "Equalizer operation failed", null)
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/environment")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "initialize" -> {
                            val sessionId = call.argument<Int>("audioSessionId") ?: 0
                            if (sessionId <= 0) {
                                result.error("NO_AUDIO_SESSION", "Start Mms playback before selecting an environment", null)
                            } else {
                                releaseEnvironmentEffects()
                                environmentBass = runCatching { BassBoost(0, sessionId) }.getOrNull()
                                environmentVirtualizer = runCatching { Virtualizer(0, sessionId) }.getOrNull()
                                environmentLoudness = runCatching { LoudnessEnhancer(sessionId) }.getOrNull()
                                result.success(mapOf(
                                    "bassBoost" to (environmentBass?.hasControl() == true),
                                    "virtualizer" to (environmentVirtualizer?.hasControl() == true),
                                    "loudnessEnhancer" to (environmentLoudness?.hasControl() == true)
                                ))
                            }
                        }
                        "applyProfile" -> {
                            val bass = call.argument<Int>("bass") ?: 0
                            val space = call.argument<Int>("space") ?: 0
                            val gain = call.argument<Int>("gainMb") ?: 0
                            val intensity = (call.argument<Int>("intensity") ?: 100).coerceIn(0, 100)
                            val scale = intensity / 100.0
                            environmentBass?.takeIf { effect -> effect.hasControl() }?.let {
                                it.setStrength((bass * scale).toInt().coerceIn(0, 1000).toShort())
                                it.enabled = bass > 0 && intensity > 0
                            }
                            environmentVirtualizer?.takeIf { effect -> effect.hasControl() }?.let {
                                it.setStrength((space * scale).toInt().coerceIn(0, 1000).toShort())
                                it.enabled = space > 0 && intensity > 0
                            }
                            environmentLoudness?.takeIf { effect -> effect.hasControl() }?.let {
                                it.setTargetGain((gain * scale).coerceIn(0.0, 1200.0).toInt())
                                it.enabled = gain > 0 && intensity > 0
                            }
                            result.success(mapOf(
                                "bassBoost" to (environmentBass?.hasControl() == true),
                                "virtualizer" to (environmentVirtualizer?.hasControl() == true),
                                "loudnessEnhancer" to (environmentLoudness?.hasControl() == true)
                            ))
                        }
                        "release" -> {
                            releaseEnvironmentEffects()
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("ENVIRONMENT", error.message ?: "Sound environment failed", null)
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/playback_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (activityDestroyed) return
                    playbackSubscriptionGeneration += 1
                    val generation = playbackSubscriptionGeneration
                    playbackEvents = events
                    // Replace any previous listener rather than attaching a
                    // second callback when Flutter re-subscribes.
                    val existingController = controllerFuture
                        ?.takeIf { it.isDone && !it.isCancelled }
                        ?.let { runCatching { it.get() }.getOrNull() }
                    playbackListener?.let { existingController?.removeListener(it) }
                    playbackListener = null
                    connectPlaybackController { controller, _ ->
                        // The stream may have been cancelled while the
                        // asynchronous MediaController connection was pending.
                        if (generation != playbackSubscriptionGeneration ||
                            playbackEvents == null || controller == null) {
                            return@connectPlaybackController
                        }
                        playbackListener?.let { controller.removeListener(it) }
                        val listener = object : Player.Listener {
                            override fun onEvents(player: Player, events: Player.Events) {
                                if (generation == playbackSubscriptionGeneration) {
                                    publishPlaybackState(player)
                                }
                            }
                        }
                        playbackListener = listener
                        activePlaybackController = controller
                        controller.addListener(listener)
                        publishPlaybackState(controller)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    playbackSubscriptionGeneration += 1
                    val controller = controllerFuture?.takeIf { it.isDone && !it.isCancelled }
                        ?.let { runCatching { it.get() }.getOrNull() }
                    playbackListener?.let { controller?.removeListener(it) }
                    playbackListener = null
                    activePlaybackController = null
                    playbackEvents = null
                    // The visualizer is only needed while a Flutter screen
                    // is observing live audio features. Stop capture as soon
                    // as the EventChannel subscription is cancelled.
                    stopOutputVisualizer()
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/downloads")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "download" -> downloadAuthorizedTrack(call, result)
                    "list" -> listAuthorizedDownloads(result)
                    "remove" -> {
                        val id = call.argument<Number>("id")?.toLong()
                        if (id == null || id <= 0L) {
                            result.error("INVALID_DOWNLOAD", "A valid download ID is required", null)
                        } else {
                            removeAuthorizedDownload(id)
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, libraryChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scanLocalAudio" -> scanLocalAudio(result)
                    "scanLocalVideos" -> scanLocalVideos(result)
                    "getArtworkBytes" -> {
                        try {
                            val uri = validatedArtworkUri(call.argument<String>("uri"))
                                ?: throw IllegalArgumentException("An artwork URI is required")
                            if (!uri.scheme.equals("content", ignoreCase = true)) {
                                throw IllegalArgumentException("Only local MediaStore artwork can be read here")
                            }
                            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                                ?: throw IllegalStateException("Album artwork is unavailable")
                            if (bytes.isEmpty() || bytes.size > 8 * 1024 * 1024) {
                                throw IllegalStateException("Album artwork is empty or too large")
                            }
                            result.success(bytes)
                        } catch (error: Exception) {
                            result.error("ARTWORK_READ_FAILED", error.message ?: "Could not load album artwork", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, playbackChannelName)
            .setMethodCallHandler { call, result ->
                val mediaController = controllerFuture?.takeIf { it.isDone && !it.isCancelled }?.let {
                    runCatching { it.get() }.getOrNull()
                }
                if (mediaController != null) {
                    executePlaybackCommand(mediaController, call, result)
                } else {
                    connectPlaybackController { controller, error ->
                        if (error != null || controller == null) {
                            result.error("PLAYBACK_CONNECTION", error ?: "Could not connect to playback service", null)
                        } else {
                            executePlaybackCommand(controller, call, result)
                        }
                    }
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/permissions")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestMedia" -> {
                        val permission = if (Build.VERSION.SDK_INT >= 33) {
                            Manifest.permission.READ_MEDIA_AUDIO
                        } else {
                            Manifest.permission.READ_EXTERNAL_STORAGE
                        }
                        requestRuntimePermission(permission, 7410, result)
                    }
                    "requestVideo" -> requestVideoRuntimePermission(result)
                    "requestMicrophone" -> requestRuntimePermission(
                        Manifest.permission.RECORD_AUDIO, 7411, result
                    )
                    "requestNotifications" -> {
                        if (Build.VERSION.SDK_INT >= 33) {
                            requestRuntimePermission(
                                Manifest.permission.POST_NOTIFICATIONS, 7412, result
                            )
                        } else {
                            result.success(mapOf("granted" to true, "permanentlyDenied" to false))
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/assistive_touch")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "hasOverlayPermission" -> {
                            result.success(Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this))
                        }
                        "requestOverlayPermission" -> {
                            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)) {
                                result.success(true)
                            } else {
                                val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName"))
                                startActivity(intent)
                                result.success(false)
                            }
                        }
                        "startOverlay" -> {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                                result.error("OVERLAY_PERMISSION_REQUIRED", "Allow display over other apps first", null)
                            } else {
                                ContextCompat.startForegroundService(this, Intent(this, MmsAssistiveTouchService::class.java)
                                    .setAction(MmsAssistiveTouchService.ACTION_START))
                                result.success(true)
                            }
                        }
                        "stopOverlay" -> {
                            stopService(Intent(this, MmsAssistiveTouchService::class.java))
                            result.success(true)
                        }
                        "getLaunchableApps" -> {
                            val launcherIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
                            val apps = packageManager.queryIntentActivities(launcherIntent, 0)
                                .mapNotNull { info ->
                                    val appPackage = info.activityInfo?.packageName ?: return@mapNotNull null
                                    if (appPackage == packageName) return@mapNotNull null
                                    mapOf(
                                        "packageName" to appPackage,
                                        "label" to info.loadLabel(packageManager).toString()
                                    )
                                }
                                .distinctBy { it["packageName"] }
                                .sortedBy { it["label"]?.lowercase() }
                            result.success(apps)
                        }
                        "getSelectedApps" -> {
                            val selected = getSharedPreferences("mms_assistive_touch", MODE_PRIVATE)
                                .getStringSet("selected_packages", emptySet()).orEmpty().toList()
                            result.success(selected)
                        }
                        "setSelectedApps" -> {
                            val requested = call.argument<List<String>>("packages")?.toSet().orEmpty()
                            if (requested.size > 30) {
                                result.error("TOO_MANY_APPS", "Select up to 30 app shortcuts", null)
                            } else {
                                val launchable = packageManager.queryIntentActivities(
                                    Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0
                                ).mapNotNull { it.activityInfo?.packageName }.toSet()
                                val safeSelection = requested.filter { it in launchable && it != packageName }.toSet()
                                getSharedPreferences("mms_assistive_touch", MODE_PRIVATE).edit()
                                    .putStringSet("selected_packages", safeSelection).apply()
                                result.success(safeSelection.toList())
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("ASSISTIVE_TOUCH", error.message ?: "Assistive Touch action failed", null)
                }
            }
    }


    private fun downloadAuthorizedTrack(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result
    ) {
        try {
            val raw = call.argument<String>("uri")?.trim()
                ?: throw IllegalArgumentException("A stream URL is required")
            val uri = Uri.parse(raw)
            val title = call.argument<String>("title")?.take(120) ?: "MMS track"
            val artist = call.argument<String>("artist")?.take(120) ?: "Unknown artist"
            val provider = call.argument<String>("provider") ?: ""
            val license = call.argument<String>("license") ?: ""
            if (!isDownloadUrlAllowed(uri, provider, license)) {
                throw SecurityException("This provider URL or licence is not approved for offline download")
            }
            val extension = uri.lastPathSegment?.substringAfterLast('.', "")?.lowercase()
                ?.takeIf { it in setOf("mp3", "m4a", "ogg", "flac", "wav", "opus") }
                ?: "mp3"
            val safeTitle = title.replace(Regex("[^A-Za-z0-9._-]+"), "_").trim('_').take(48)
                .ifBlank { "mms_track" }
            val request = DownloadManager.Request(uri)
                .setTitle(title)
                .setDescription("$artist · $provider · $license")
                .setMimeType("audio/*")
                .setAllowedOverMetered(true)
                .setAllowedOverRoaming(false)
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                .setDestinationInExternalFilesDir(
                    this,
                    Environment.DIRECTORY_MUSIC,
                    "$safeTitle-${System.currentTimeMillis()}.$extension"
                )
            val manager = getSystemService(DOWNLOAD_SERVICE) as DownloadManager
            val id = manager.enqueue(request)
            val prefs = getSharedPreferences(DOWNLOAD_PREFS, MODE_PRIVATE)
            val rows = runCatching { JSONArray(prefs.getString(DOWNLOAD_ROWS, "[]")) }.getOrDefault(JSONArray())
            rows.put(JSONObject()
                .put("id", id)
                .put("title", title)
                .put("artist", artist)
                .put("provider", provider)
                .put("license", license))
            prefs.edit().putString(DOWNLOAD_ROWS, rows.toString()).apply()
            result.success(id)
        } catch (error: Exception) {
            result.error("DOWNLOAD_FAILED", error.message ?: "Could not queue this download", null)
        }
    }

    private fun isDownloadUrlAllowed(uri: Uri, provider: String, rawLicense: String): Boolean {
        if (!uri.scheme.equals("https", true) || uri.host.isNullOrBlank() || uri.userInfo != null) return false
        val license = rawLicense.trim().lowercase()
        if (license.contains("by-nc") || license.contains("by/ nc") ||
            license.contains("by-nd") || license.contains("by/ nd") ||
            license.contains("noncommercial") || license.contains("non-commercial") ||
            license.contains("no-derivatives")) return false
        val permissive = license.contains("creativecommons.org/publicdomain/zero/") ||
            license.contains("creativecommons.org/publicdomain/mark/") ||
            Regex("creativecommons\\.org/licenses/by/(3\\.0|4\\.0)(/|$)").containsMatchIn(license) ||
            Regex("creativecommons\\.org/licenses/by-sa/(3\\.0|4\\.0)(/|$)").containsMatchIn(license) ||
            license.startsWith("cc0") ||
            Regex("^cc by (3\\.0|4\\.0)$").matches(license)
        if (!permissive) return false
        return when (provider) {
            "Audius" -> uri.host?.equals("api.audius.co", true) == true && uri.path.orEmpty().startsWith("/v1/tracks/") && uri.path.orEmpty().endsWith("/stream")
            "Internet Archive" -> uri.host?.equals("archive.org", true) == true && uri.path.orEmpty().startsWith("/download/")
            else -> false
        }
    }

    private fun listAuthorizedDownloads(result: MethodChannel.Result) {
        try {
            val prefs = getSharedPreferences(DOWNLOAD_PREFS, MODE_PRIVATE)
            val rows = JSONArray(prefs.getString(DOWNLOAD_ROWS, "[]"))
            val manager = getSystemService(DOWNLOAD_SERVICE) as DownloadManager
            val output = mutableListOf<Map<String, Any?>>()
            for (index in 0 until rows.length()) {
                val item = rows.optJSONObject(index) ?: continue
                val id = item.optLong("id", -1L)
                if (id <= 0L) continue
                val cursor = manager.query(DownloadManager.Query().setFilterById(id))
                cursor?.use {
                    if (!it.moveToFirst()) return@use
                    val statusValue = it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                    val status = when (statusValue) {
                        DownloadManager.STATUS_PENDING -> "pending"
                        DownloadManager.STATUS_RUNNING -> "downloading"
                        DownloadManager.STATUS_PAUSED -> "paused"
                        DownloadManager.STATUS_SUCCESSFUL -> "completed"
                        DownloadManager.STATUS_FAILED -> "failed"
                        else -> "unknown"
                    }
                    val localUri = it.getString(it.getColumnIndexOrThrow(DownloadManager.COLUMN_LOCAL_URI))
                    val total = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                    val soFar = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                    output.add(mapOf(
                        "id" to id,
                        "title" to item.optString("title", "MMS track"),
                        "artist" to item.optString("artist", "Unknown artist"),
                        "provider" to item.optString("provider", ""),
                        "license" to item.optString("license", ""),
                        "status" to status,
                        "uri" to if (status == "completed") (localUri ?: "") else "",
                        "bytesTotal" to total,
                        "bytesDownloaded" to soFar
                    ))
                }
            }
            result.success(output)
        } catch (error: Exception) {
            result.error("DOWNLOAD_LIST_FAILED", error.message ?: "Could not load offline downloads", null)
        }
    }

    private fun removeAuthorizedDownload(id: Long) {
        val manager = getSystemService(DOWNLOAD_SERVICE) as DownloadManager
        manager.remove(id)
        val prefs = getSharedPreferences(DOWNLOAD_PREFS, MODE_PRIVATE)
        val rows = JSONArray(prefs.getString(DOWNLOAD_ROWS, "[]"))
        val kept = JSONArray()
        for (index in 0 until rows.length()) {
            val item = rows.optJSONObject(index) ?: continue
            if (item.optLong("id") != id) kept.put(item)
        }
        prefs.edit().putString(DOWNLOAD_ROWS, kept.toString()).apply()
    }

    private fun scanLocalAudio(result: MethodChannel.Result) {
        val permission = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_AUDIO
                         else Manifest.permission.READ_EXTERNAL_STORAGE
        if (ActivityCompat.checkSelfPermission(this, permission) != PackageManager.PERMISSION_GRANTED) {
            if (pendingLibraryResult != null) {
                result.error("PERMISSION_PENDING", "Music permission request is already active", null)
                return
            }
            pendingLibraryResult = result
            ActivityCompat.requestPermissions(this, arrayOf(permission), 7402)
            return
        }
        completeAudioScan(result)
    }

    private fun scanLocalVideos(result: MethodChannel.Result) {
        val hasVideoPermission = if (Build.VERSION.SDK_INT >= 34) {
            ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_VIDEO) == PackageManager.PERMISSION_GRANTED ||
                ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) == PackageManager.PERMISSION_GRANTED
        } else if (Build.VERSION.SDK_INT >= 33) {
            ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_VIDEO) == PackageManager.PERMISSION_GRANTED
        } else {
            ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }
        if (!hasVideoPermission) {
            if (pendingVideoLibraryResult != null) {
                result.error("PERMISSION_PENDING", "Video permission request is already active", null)
                return
            }
            pendingVideoLibraryResult = result
            val permissions = when {
                Build.VERSION.SDK_INT >= 34 -> arrayOf(
                    Manifest.permission.READ_MEDIA_VIDEO,
                    Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED
                )
                Build.VERSION.SDK_INT >= 33 -> arrayOf(Manifest.permission.READ_MEDIA_VIDEO)
                else -> arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
            }
            ActivityCompat.requestPermissions(this, permissions, 7403)
            return
        }
        completeVideoScan(result)
    }

    private fun completeVideoScan(result: MethodChannel.Result) {
        try {
            result.success(queryLocalVideos())
        } catch (_: SecurityException) {
            result.error("VIDEO_ACCESS_REVOKED", "Video access changed. Grant video permission and try again.", null)
        } catch (error: Exception) {
            result.error("VIDEO_SCAN_FAILED", error.message ?: "Could not scan device videos", null)
        }
    }

    private fun queryLocalVideos(): List<Map<String, Any>> {
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
            MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        else MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Video.Media._ID,
            MediaStore.Video.Media.DISPLAY_NAME,
            MediaStore.Video.Media.DURATION,
            MediaStore.Video.Media.SIZE,
            MediaStore.Video.Media.DATE_MODIFIED
        )
        val selection = "${MediaStore.Video.Media.DURATION} > 0"
        val sortOrder = "${MediaStore.Video.Media.DATE_MODIFIED} DESC"
        val videos = mutableListOf<Map<String, Any>>()
        val cursor = contentResolver.query(collection, projection, selection, null, sortOrder)
            ?: throw IllegalStateException("The media provider did not return a video cursor")
        cursor.use {
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media._ID)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DISPLAY_NAME)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DURATION)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.SIZE)
            val modifiedCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DATE_MODIFIED)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val duration = cursor.getLong(durationCol)
                if (duration <= 0L) continue
                videos.add(mapOf(
                    "id" to id.toString(),
                    "uri" to Uri.withAppendedPath(collection, id.toString()).toString(),
                    "title" to (cursor.getString(nameCol) ?: "Untitled video"),
                    "durationMs" to duration,
                    "sizeBytes" to cursor.getLong(sizeCol),
                    "dateModified" to cursor.getLong(modifiedCol)
                ))
            }
        }
        return videos
    }

    private fun completeAudioScan(result: MethodChannel.Result) {
        try {
            result.success(queryLocalAudio())
        } catch (_: SecurityException) {
            result.error("AUDIO_ACCESS_REVOKED", "Audio access changed. Grant music permission and try again.", null)
        } catch (error: Exception) {
            result.error("AUDIO_SCAN_FAILED", error.message ?: "Could not scan device audio", null)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode in setOf(7410, 7411, 7412, 7413)) {
            val callback = pendingPermissionResults.remove(requestCode)
            val granted = if (requestCode == 7413) {
                grantResults.any { it == PackageManager.PERMISSION_GRANTED }
            } else {
                grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            }
            val permission = permissions.firstOrNull()
            val wasAskedBefore = permissionWasAskedBefore.remove(requestCode) == true
            val permanentlyDenied = !granted && permission != null && wasAskedBefore &&
                !ActivityCompat.shouldShowRequestPermissionRationale(this, permission)
            callback?.success(mapOf("granted" to granted, "permanentlyDenied" to permanentlyDenied))
            return
        }
        if (requestCode == 7402) {
            val callback = pendingLibraryResult
            pendingLibraryResult = null
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                callback?.let { completeAudioScan(it) }
            } else callback?.error("PERMISSION_DENIED", "Allow audio access to scan music stored on this device", null)
        }
        if (requestCode == 7403) {
            val callback = pendingVideoLibraryResult
            pendingVideoLibraryResult = null
            if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
                callback?.let { completeVideoScan(it) }
            } else callback?.error("PERMISSION_DENIED", "Allow video access to scan videos stored on this device", null)
        }
    }

    private fun queryLocalAudio(): List<Map<String, Any>> {
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        else MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(MediaStore.Audio.Media._ID, MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST, MediaStore.Audio.Media.ALBUM, MediaStore.Audio.Media.ALBUM_ID, MediaStore.Audio.Media.DURATION)
        val selection = MediaStore.Audio.Media.IS_MUSIC + " != 0"
        val sortOrder = MediaStore.Audio.Media.TITLE + " COLLATE NOCASE ASC"
        val tracks = mutableListOf<Map<String, Any>>()
        val cursor = contentResolver.query(collection, projection, selection, null, sortOrder)
            ?: throw IllegalStateException("The media provider did not return a music cursor")
        cursor.use {
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val duration = cursor.getLong(durationCol)
                val albumId = cursor.getLong(albumIdCol)
                if (duration <= 0L) continue
                val artworkUri = if (albumId > 0L)
                    "content://media/external/audio/albumart/$albumId" else ""
                tracks.add(mapOf("id" to id.toString(),
                    "uri" to Uri.withAppendedPath(collection, id.toString()).toString(),
                    "title" to (cursor.getString(titleCol) ?: "Unknown track"),
                    "artist" to (cursor.getString(artistCol)?.takeUnless { it == "<unknown>" } ?: "Unknown artist"),
                    "album" to (cursor.getString(albumCol)?.takeUnless { it == "<unknown>" } ?: "Unknown album"),
                    "artworkUri" to artworkUri,
                    "durationMs" to duration))
            }
        }
        return tracks
    }

    private fun requestVideoRuntimePermission(result: MethodChannel.Result) {
        val hasAccess = if (Build.VERSION.SDK_INT >= 34) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_VIDEO) == PackageManager.PERMISSION_GRANTED ||
                ContextCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) == PackageManager.PERMISSION_GRANTED
        } else if (Build.VERSION.SDK_INT >= 33) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_VIDEO) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }
        if (hasAccess) {
            result.success(mapOf("granted" to true, "permanentlyDenied" to false))
            return
        }
        if (pendingPermissionResults.containsKey(7413)) {
            result.error("PERMISSION_PENDING", "Video permission request is already active", null)
            return
        }
        val permissions = when {
            Build.VERSION.SDK_INT >= 34 -> arrayOf(
                Manifest.permission.READ_MEDIA_VIDEO,
                Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED
            )
            Build.VERSION.SDK_INT >= 33 -> arrayOf(Manifest.permission.READ_MEDIA_VIDEO)
            else -> arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        val permissionPrefs = getSharedPreferences("mms_runtime_permissions", MODE_PRIVATE)
        permissionWasAskedBefore[7413] = permissionPrefs.getBoolean("video_access", false)
        permissionPrefs.edit().putBoolean("video_access", true).apply()
        pendingPermissionResults[7413] = result
        ActivityCompat.requestPermissions(this, permissions, 7413)
    }

    private fun requestRuntimePermission(
        permission: String,
        requestCode: Int,
        result: MethodChannel.Result
    ) {
        if (ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED) {
            result.success(mapOf("granted" to true, "permanentlyDenied" to false))
            return
        }
        if (pendingPermissionResults.containsKey(requestCode)) {
            result.error("PERMISSION_PENDING", "This permission request is already active", null)
            return
        }
        if (requestCode == 7412) notificationPermissionRequested = true
        val permissionPrefs = getSharedPreferences("mms_runtime_permissions", MODE_PRIVATE)
        permissionWasAskedBefore[requestCode] = permissionPrefs.getBoolean(permission, false)
        permissionPrefs.edit().putBoolean(permission, true).apply()
        pendingPermissionResults[requestCode] = result
        ActivityCompat.requestPermissions(this, arrayOf(permission), requestCode)
    }

    private fun currentAudioOutputStatus(): Map<String, Any> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return mapOf("kind" to "unknown", "label" to "Audio output", "stereo" to false, "channels" to 1)
        }
        val outputs = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).toList()
        val external = outputs.filter { device ->
            device.type != AudioDeviceInfo.TYPE_BUILTIN_SPEAKER &&
                device.type != AudioDeviceInfo.TYPE_BUILTIN_EARPIECE
        }
        val selected = external.firstOrNull { it.type in setOf(
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
            AudioDeviceInfo.TYPE_BLE_HEADSET
        ) } ?: external.firstOrNull()
            ?: outputs.firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
            ?: outputs.firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_EARPIECE }
        if (selected == null) {
            return mapOf("kind" to "unknown", "label" to "Audio output unavailable", "stereo" to false, "channels" to 1)
        }
        val type = selected.type
        val kind = when (type) {
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES, AudioDeviceInfo.TYPE_WIRED_HEADSET -> "wired_headphones"
            AudioDeviceInfo.TYPE_USB_HEADSET -> "usb_headset"
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLE_HEADSET -> "bluetooth_headphones"
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO -> "bluetooth_call_audio"
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> "built_in_speaker"
            AudioDeviceInfo.TYPE_BUILTIN_EARPIECE -> "earpiece"
            else -> "external_audio"
        }
        val reportedChannels = selected.channelCounts.maxOrNull() ?: 0
        val stereo = when (type) {
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> reportedChannels >= 2
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO, AudioDeviceInfo.TYPE_BUILTIN_EARPIECE -> false
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_BLE_HEADSET -> reportedChannels == 0 || reportedChannels >= 2
            else -> reportedChannels >= 2
        }
        val label = when (kind) {
            "wired_headphones" -> "Wired headphones"
            "usb_headset" -> "USB headset"
            "bluetooth_headphones" -> "Bluetooth audio"
            "bluetooth_call_audio" -> "Bluetooth call audio"
            "built_in_speaker" -> "Phone speaker"
            "earpiece" -> "Phone earpiece"
            else -> "External audio"
        }
        return mapOf(
            "kind" to kind,
            "label" to label,
            "stereo" to stereo,
            "channels" to if (stereo) 2 else 1,
            "deviceId" to selected.id
        )
    }

    private fun publishPlaybackState(player: Player) {
        if (player.isPlaying) startOutputVisualizer() else stopOutputVisualizer()
        latestPlaybackState = mapOf(
                "isPlaying" to player.isPlaying,
                "playbackState" to player.playbackState,
                "title" to (player.mediaMetadata.title?.toString() ?: ""),
                "artist" to (player.mediaMetadata.artist?.toString() ?: ""),
                "resumeKey" to (player.mediaMetadata.extras?.getString("mmsResumeKey") ?: ""),
                "artworkUri" to (player.mediaMetadata.artworkUri?.toString() ?: ""),
                "positionMs" to player.currentPosition,
                "durationMs" to player.duration.coerceAtLeast(0L),
                "currentIndex" to player.currentMediaItemIndex,
                "queueSize" to player.mediaItemCount,
                "shuffleEnabled" to player.shuffleModeEnabled,
                "repeatMode" to player.repeatMode,
                "audioSessionId" to MmsPlaybackService.currentAudioSessionId
            ) + liveAudioFeatures
        playbackEvents?.success(latestPlaybackState)
    }


    private fun startOutputVisualizer() {
        if (outputVisualizer != null) return
        val sessionId = MmsPlaybackService.currentAudioSessionId
        if (sessionId <= 0) return
        try {
            val v = Visualizer(sessionId)
            v.captureSize = Visualizer.getCaptureSizeRange()[1]
            v.setDataCaptureListener(object : Visualizer.OnDataCaptureListener {
                override fun onWaveFormDataCapture(v: Visualizer, waveform: ByteArray, samplingRate: Int) {
                    val samples = FloatArray(waveform.size) { i -> ((waveform[i].toInt() and 0xFF) - 128) / 128f }
                    liveAudioFeatures = analyzer.analyze(samples, (samplingRate / 1000).coerceAtLeast(1))
                    MmsNotificationWaveContract.update(liveAudioFeatures)
                    MmsNotificationWaveContract.updateWaveform(waveform)
                    val notificationNow = SystemClock.elapsedRealtime()
                    if (notificationNow - lastNotificationRefreshMs >= 1000L) {
                        lastNotificationRefreshMs = notificationNow
                        MmsPlaybackService.notificationProvider?.refreshNotification()
                    }
                    val now = SystemClock.elapsedRealtime()
                    if (now - lastPlaybackTickMs >= 250L) {
                        lastPlaybackTickMs = now
                        mainThreadHandler.post {
                            if (!activityDestroyed) {
                                activePlaybackController?.let { publishPlaybackState(it) }
                            }
                        }
                    }
                }
                override fun onFftDataCapture(v: Visualizer, fft: ByteArray, samplingRate: Int) = Unit
            }, Visualizer.getMaxCaptureRate() / 2, true, false)
            v.enabled = true
            outputVisualizer = v
        } catch (_: Exception) { outputVisualizer = null }
    }

    private fun stopOutputVisualizer() {
        try { outputVisualizer?.enabled = false } catch (_: Exception) {}
        try { outputVisualizer?.release() } catch (_: Exception) {}
        outputVisualizer = null
        analyzer.reset()
        liveAudioFeatures = mapOf("bass" to 0.0, "mid" to 0.0, "treble" to 0.0, "energy" to 0.0, "beat" to 0.0)
        MmsNotificationWaveContract.update(liveAudioFeatures)
        MmsNotificationWaveContract.updateWaveform(byteArrayOf())
    }

    override fun onDestroy() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            audioDeviceCallback?.let { runCatching { audioManager.unregisterAudioDeviceCallback(it) } }
        }
        audioDeviceCallback = null
        audioOutputEvents = null

        // Mark the Activity unavailable before releasing resources so delayed
        // MediaController callbacks cannot attach listeners or touch a dead UI.
        activityDestroyed = true
        // Invalidate any controller connection callback still in flight.
        playbackSubscriptionGeneration += 1
        val controller = controllerFuture
            ?.takeIf { it.isDone && !it.isCancelled }
            ?.let { runCatching { it.get() }.getOrNull() }
        playbackListener?.let { listener ->
            runCatching { controller?.removeListener(listener) }
        }
        playbackListener = null
        activePlaybackController = null
        playbackEvents = null

        // A permission dialog can outlive this Activity instance. Do not keep
        // a MethodChannel.Result that can never be completed by this instance.
        pendingLibraryResult?.let { pending ->
            runCatching {
                pending.error("ACTIVITY_DESTROYED", "Audio scan was interrupted; please try again.", null)
            }
        }
        pendingLibraryResult = null

        stopOutputVisualizer()
        runCatching { equalizer?.release() }
        equalizer = null
        releaseEnvironmentEffects()
        controllerFuture?.let { future ->
            runCatching { MediaController.releaseFuture(future) }
        }
        controllerFuture = null
        super.onDestroy()
    }

    private fun releaseEnvironmentEffects() {
        try { environmentBass?.release() } catch (_: Exception) {}
        try { environmentVirtualizer?.release() } catch (_: Exception) {}
        try { environmentLoudness?.release() } catch (_: Exception) {}
        environmentBass = null
        environmentVirtualizer = null
        environmentLoudness = null
    }

    private fun connectPlaybackController(onConnected: (MediaController?, String?) -> Unit) {
        if (activityDestroyed || isFinishing || isDestroyed) {
            onConnected(null, "Activity is no longer available")
            return
        }
        val existing = controllerFuture
        if (existing != null) {
            existing.addListener({
                if (activityDestroyed || isFinishing || isDestroyed) return@addListener
                try {
                    onConnected(existing.get(), null)
                } catch (error: Exception) {
                    // A completed failed/cancelled future must not poison all
                    // later playback attempts. Only clear the future we read;
                    // a newer connection may already have replaced it.
                    if (controllerFuture === existing) {
                        controllerFuture = null
                    }
                    onConnected(null, error.message ?: "Media controller connection failed")
                }
            }, ContextCompat.getMainExecutor(this))
            return
        }

        try {
            val serviceIntent = Intent(this, MmsPlaybackService::class.java)
            ContextCompat.startForegroundService(this, serviceIntent)
            val token = SessionToken(this, ComponentName(this, MmsPlaybackService::class.java))
            val future = MediaController.Builder(this, token).buildAsync()
            controllerFuture = future
            future.addListener({
                if (activityDestroyed || isFinishing || isDestroyed) return@addListener
                try {
                    onConnected(future.get(), null)
                } catch (error: Exception) {
                    if (controllerFuture === future) {
                        controllerFuture = null
                    }
                    onConnected(null, error.message ?: "Media controller connection failed")
                }
            }, ContextCompat.getMainExecutor(this))
        } catch (error: Exception) {
            if (!activityDestroyed && !isFinishing && !isDestroyed) {
                onConnected(null, error.message ?: "Could not start playback service")
            }
        }
    }

    private fun validatedPlaybackUri(raw: String?): Uri {
        if (raw.isNullOrBlank()) {
            throw IllegalArgumentException("A media URI is required")
        }
        val uri = Uri.parse(raw.trim())
        val validHttps = uri.scheme.equals("https", ignoreCase = true) &&
            !uri.host.isNullOrBlank() && uri.userInfo == null
        val validMediaStore = uri.scheme.equals("content", ignoreCase = true) &&
            uri.authority == "media"
        val musicRoot = getExternalFilesDir(Environment.DIRECTORY_MUSIC)?.canonicalFile
        val narrationRoot = runCatching { File(filesDir, "mms_narration").canonicalFile }.getOrNull()
        val candidate = if (uri.scheme.equals("file", ignoreCase = true) && !uri.path.isNullOrBlank())
            runCatching { File(uri.path!!).canonicalFile }.getOrNull() else null
        val validMusicFile = musicRoot != null && candidate != null && candidate.isFile &&
            candidate.canonicalPath.startsWith(musicRoot.canonicalPath + File.separator)
        val validNarrationFile = narrationRoot != null && candidate != null && candidate.isFile &&
            candidate.canonicalPath.startsWith(narrationRoot.canonicalPath + File.separator)
        if (!validHttps && !validMediaStore && !validMusicFile && !validNarrationFile) {
            throw IllegalArgumentException("Only HTTPS streams, Android MediaStore URIs and MMS-managed app audio files are supported")
        }
        return uri
    }

    private fun validatedArtworkUri(raw: String?): Uri? {
        if (raw.isNullOrBlank()) return null
        val uri = Uri.parse(raw.trim())
        val validHttps = uri.scheme.equals("https", ignoreCase = true) &&
            !uri.host.isNullOrBlank() && uri.userInfo == null
        val validAlbumArt = uri.scheme.equals("content", ignoreCase = true) &&
            uri.authority == "media" && (uri.path?.contains("/audio/albumart/") == true)
        if (!validHttps && !validAlbumArt) {
            throw IllegalArgumentException("Artwork must be an HTTPS image or Android MediaStore album-art URI")
        }
        return uri
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= 33 &&
            !notificationPermissionRequested &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            notificationPermissionRequested = true
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                7412
            )
        }
    }

    private fun executePlaybackCommand(
        controller: MediaController,
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result
    ) {
        try {
            when (call.method) {
                "play" -> {
                    requestNotificationPermissionIfNeeded()
                    val uri = validatedPlaybackUri(call.argument<String>("uri")).toString()
                    val title = call.argument<String>("title") ?: "MMS"
                    val artist = call.argument<String>("artist") ?: "Unknown artist"
                    val album = call.argument<String>("album") ?: "Unknown album"
                    val metadata = androidx.media3.common.MediaMetadata.Builder()
                        .setTitle(title).setArtist(artist).setAlbumTitle(album)
                    validatedArtworkUri(call.argument<String>("artworkUri"))?.let { metadata.setArtworkUri(it) }
                    val item = MediaItem.Builder().setUri(uri).setMediaMetadata(metadata.build()).build()
                    controller.setMediaItem(item)
                    controller.prepare()
                    controller.play()
                }
                "queue" -> {
                    requestNotificationPermissionIfNeeded()
                    val tracks = call.argument<List<Map<String, String>>>("tracks")
                    if (tracks.isNullOrEmpty() || tracks.size > 500) {
                        result.error("INVALID_QUEUE", "Queue must contain between 1 and 500 tracks", null)
                        return
                    }
                    val items = tracks.map { track ->
                        val uri = validatedPlaybackUri(track["uri"])
                        val metadata = androidx.media3.common.MediaMetadata.Builder()
                            .setTitle(track["title"] ?: "MMS")
                            .setArtist(track["artist"] ?: "Unknown artist")
                            .setAlbumTitle(track["album"] ?: "Unknown album")
                        validatedArtworkUri(track["artworkUri"])?.let { metadata.setArtworkUri(it) }
                        track["resumeKey"]?.takeIf { it.isNotBlank() }?.let { key ->
                            metadata.setExtras(Bundle().apply { putString("mmsResumeKey", key) })
                        }
                        MediaItem.Builder().setUri(uri).setMediaMetadata(metadata.build()).build()
                    }
                    val requestedStartIndex = call.argument<Int>("startIndex") ?: 0
                    val requestedStartPositionMs = call.argument<Number>("startPositionMs")?.toLong() ?: 0L
                    if (requestedStartPositionMs < 0L) {
                        result.error("INVALID_POSITION", "A non-negative queue start position is required", null)
                        return
                    }
                    if (requestedStartIndex !in items.indices) {
                        result.error("INVALID_QUEUE_INDEX", "Queue start index is outside the queue", null)
                        return
                    }
                    controller.setMediaItems(items, requestedStartIndex, requestedStartPositionMs)
                    controller.prepare()
                    controller.play()
                }
                "pause" -> controller.pause()
                "resume" -> controller.play()
                "next" -> controller.seekToNextMediaItem()
                "previous" -> controller.seekToPreviousMediaItem()
                "seekTo" -> {
                    val positionMs = call.argument<Number>("positionMs")?.toLong()
                    if (positionMs == null || positionMs < 0L) {
                        result.error("INVALID_POSITION", "A non-negative seek position is required", null)
                        return
                    }
                    controller.seekTo(positionMs)
                }
                "stop" -> {
                    controller.stop()
                    controller.clearMediaItems()
                }
                "setShuffleEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled")
                    if (enabled == null) {
                        result.error("INVALID_SHUFFLE", "Shuffle state is required", null)
                        return
                    }
                    controller.shuffleModeEnabled = enabled
                }
                "setRepeatMode" -> {
                    val mode = call.argument<Int>("mode")
                    if (mode == null || mode !in Player.REPEAT_MODE_OFF..Player.REPEAT_MODE_ALL) {
                        result.error("INVALID_REPEAT", "Repeat mode must be 0 (off), 1 (one) or 2 (all)", null)
                        return
                    }
                    controller.repeatMode = mode
                }
                "setSleepTimer" -> {
                    val minutes = call.argument<Int>("minutes")
                    if (minutes == null || minutes !in 15..120) {
                        result.error("INVALID_SLEEP_TIMER", "Sleep timer must be between 15 and 120 minutes", null)
                        return
                    }
                    val remaining = MmsPlaybackService.scheduleSleepTimer(minutes)
                    if (remaining == null) {
                        result.error("NO_PLAYBACK_SERVICE", "Start MMS playback before setting a sleep timer", null)
                        return
                    }
                    result.success(remaining)
                    return
                }
                "cancelSleepTimer" -> {
                    MmsPlaybackService.cancelSleepTimer()
                    result.success(null)
                    return
                }
                "getSleepTimerRemaining" -> {
                    result.success(MmsPlaybackService.sleepTimerRemainingMs())
                    return
                }
                "setVolume" -> {
                    val volume = call.argument<Number>("volume")?.toFloat()
                    if (volume == null || !volume.isFinite() || volume !in 0f..1f) {
                        result.error("INVALID_VOLUME", "Volume must be between 0 and 1", null)
                        return
                    }
                    MmsPlaybackService.setMasterVolume(volume)
                }
                "setCrossfadeDuration" -> {
                    val durationMs = call.argument<Number>("durationMs")?.toLong()
                    if (durationMs == null || durationMs !in 0L..12_000L) {
                        result.error("INVALID_CROSSFADE", "Crossfade must be between 0 and 12 seconds", null)
                        return
                    }
                    MmsPlaybackService.setCrossfadeDurationMs(durationMs)
                }
                "getCrossfadeDuration" -> {
                    result.success(MmsPlaybackService.crossfadeDurationMs())
                    return
                }
                "setSpeed" -> {
                    val speed = call.argument<Number>("speed")?.toFloat()
                    if (speed == null || !speed.isFinite() || speed !in 0.5f..2f) {
                        result.error("INVALID_SPEED", "Playback speed must be between 0.5 and 2", null)
                        return
                    }
                    controller.setPlaybackSpeed(speed)
                }
                else -> {
                    result.notImplemented()
                    return
                }
            }
            result.success(null)
        } catch (error: Exception) {
            result.error("PLAYBACK_COMMAND", error.message ?: "Playback command failed", null)
        }
    }
}
