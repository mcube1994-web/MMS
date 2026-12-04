package com.thecube.the_cube

import android.content.ComponentName
import android.content.Intent
import android.media.audiofx.Equalizer
import android.media.audiofx.Visualizer
import android.media.audiofx.BassBoost
import android.media.audiofx.Virtualizer
import android.media.audiofx.LoudnessEnhancer
import android.Manifest
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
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
import kotlin.math.ln

class MainActivity : FlutterActivity() {
    private val audioChannelName = "com.thecube/audio_features"
    private val playbackChannelName = "com.thecube/playback"
    private val libraryChannelName = "com.thecube/library"
    private var pendingLibraryResult: MethodChannel.Result? = null
    private var pendingVideoResult: MethodChannel.Result? = null
    private val analyzer = AudioFeatureAnalyzer()
    private var outputVisualizer: Visualizer? = null
    private var equalizer: Equalizer? = null
    private var environmentBass: BassBoost? = null
    private var environmentVirtualizer: Virtualizer? = null
    private var environmentLoudness: LoudnessEnhancer? = null
    @Volatile private var liveAudioFeatures = mapOf<String, Any>("bass" to 0.0, "lowMid" to 0.0, "mid" to 0.0, "highMid" to 0.0, "treble" to 0.0, "energy" to 0.0, "beat" to 0.0, "spectrum" to List(48) { 0.0 })
    @Volatile private var latestPlaybackState: Map<String, Any> = emptyMap()
    private var playbackEvents: EventChannel.EventSink? = null
    private var playbackListener: Player.Listener? = null
    private var playbackSubscriptionGeneration: Long = 0L
    private var controllerFuture: ListenableFuture<MediaController>? = null
    @Volatile private var activityDestroyed = false

    private var shortcutEvents: EventChannel.EventSink? = null
    private var pendingShortcut: String? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == "com.mms.OPEN_SHORTCUT") {
            intent.getStringExtra("mms_shortcut")?.let { shortcut ->
                pendingShortcut = shortcut
                shortcutEvents?.success(shortcut)
                pendingShortcut = null
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mms/shortcut_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    shortcutEvents = events
                    val pending = intent?.takeIf { it.action == "com.mms.OPEN_SHORTCUT" }?.getStringExtra("mms_shortcut")
                    if (!pending.isNullOrBlank()) {
                        events?.success(pending)
                        intent?.action = null
                    }
                }
                override fun onCancel(arguments: Any?) { shortcutEvents = null }
            })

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


        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.thecube/equalizer")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "initialize" -> {
                            val sessionId = call.argument<Int>("audioSessionId") ?: 0
                            if (sessionId <= 0) {
                                result.error("NO_AUDIO_SESSION", "Start Cube playback before enabling the equalizer", null)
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
                            for (i in 0 until count) {
                                val sourceIndex = if (count <= 1) 0 else (i * 9.0 / (count - 1)).toInt()
                                eq.setBandLevel(i.toShort(), levels[sourceIndex].coerceIn(range[0].toInt(), range[1].toInt()).toShort())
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.thecube/environment")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "initialize" -> {
                            val sessionId = call.argument<Int>("audioSessionId") ?: 0
                            if (sessionId <= 0) {
                                result.error("NO_AUDIO_SESSION", "Start Cube playback before selecting an environment", null)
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

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.thecube/playback_events")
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
                    playbackEvents = null
                    // The visualizer is only needed while a Flutter screen
                    // is observing live audio features. Stop capture as soon
                    // as the EventChannel subscription is cancelled.
                    stopOutputVisualizer()
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, libraryChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "scanLocalAudio") scanLocalAudio(result)
                else result.notImplemented()
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.thecube/video_library")
            .setMethodCallHandler { call, result ->
                if (call.method == "scanLocalVideos") scanLocalVideos(result)
                else result.notImplemented()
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
    }


    private fun scanLocalVideos(result: MethodChannel.Result) {
        val permission = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_VIDEO
                         else Manifest.permission.READ_EXTERNAL_STORAGE
        if (ActivityCompat.checkSelfPermission(this, permission) != PackageManager.PERMISSION_GRANTED) {
            if (pendingVideoResult != null) {
                result.error("PERMISSION_PENDING", "Video permission request is already active", null)
                return
            }
            pendingVideoResult = result
            ActivityCompat.requestPermissions(this, arrayOf(permission), 7403)
            return
        }
        completeVideoScan(result)
    }

    private fun completeVideoScan(result: MethodChannel.Result) {
        try {
            result.success(queryLocalVideos())
        } catch (_: SecurityException) {
            result.error("VIDEO_ACCESS_REVOKED", "Allow video access to scan local videos", null)
        } catch (error: Exception) {
            result.error("VIDEO_SCAN_FAILED", error.message ?: "Could not scan videos", null)
        }
    }

    private fun queryLocalVideos(): List<Map<String, Any>> {
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
            MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        else MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(MediaStore.Video.Media._ID, MediaStore.Video.Media.DISPLAY_NAME,
            MediaStore.Video.Media.DURATION, MediaStore.Video.Media.SIZE, MediaStore.Video.Media.MIME_TYPE)
        val videos = mutableListOf<Map<String, Any>>()
        val cursor = contentResolver.query(collection, projection, null, null,
            MediaStore.Video.Media.DATE_ADDED + " DESC")
            ?: throw IllegalStateException("The media provider did not return a video cursor")
        cursor.use {
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media._ID)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DISPLAY_NAME)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DURATION)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.SIZE)
            val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.MIME_TYPE)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val duration = cursor.getLong(durationCol)
                val size = cursor.getLong(sizeCol)
                if (duration <= 0L || size <= 0L) continue
                videos.add(mapOf("id" to id.toString(),
                    "uri" to Uri.withAppendedPath(collection, id.toString()).toString(),
                    "title" to (cursor.getString(nameCol) ?: "Untitled video"),
                    "durationMs" to duration, "sizeBytes" to size,
                    "mimeType" to (cursor.getString(mimeCol) ?: "video/*")))
            }
        }
        return videos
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
        if (requestCode == 7402) {
            val callback = pendingLibraryResult
            pendingLibraryResult = null
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) callback?.let { completeAudioScan(it) }
            else callback?.error("PERMISSION_DENIED", "Allow audio access to scan music stored on this device", null)
        } else if (requestCode == 7403) {
            val callback = pendingVideoResult
            pendingVideoResult = null
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) callback?.let { completeVideoScan(it) }
            else callback?.error("PERMISSION_DENIED", "Allow video access to scan videos stored on this device", null)
        }
    }

    private fun queryLocalAudio(): List<Map<String, Any>> {
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        else MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(MediaStore.Audio.Media._ID, MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST, MediaStore.Audio.Media.ALBUM, MediaStore.Audio.Media.DURATION)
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
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val duration = cursor.getLong(durationCol)
                if (duration <= 0L) continue
                tracks.add(mapOf("id" to id.toString(),
                    "uri" to Uri.withAppendedPath(collection, id.toString()).toString(),
                    "title" to (cursor.getString(titleCol) ?: "Unknown track"),
                    "artist" to (cursor.getString(artistCol)?.takeUnless { it == "<unknown>" } ?: "Unknown artist"),
                    "album" to (cursor.getString(albumCol)?.takeUnless { it == "<unknown>" } ?: "Unknown album"),
                    "durationMs" to duration))
            }
        }
        return tracks
    }

    private fun publishPlaybackState(player: Player) {
        if (player.isPlaying) startOutputVisualizer() else stopOutputVisualizer()
        latestPlaybackState = mapOf(
                "isPlaying" to player.isPlaying,
                "playbackState" to player.playbackState,
                "title" to (player.mediaMetadata.title?.toString() ?: ""),
                "positionMs" to player.currentPosition,
                "durationMs" to player.duration.coerceAtLeast(0L),
                "currentIndex" to player.currentMediaItemIndex,
                "queueSize" to player.mediaItemCount,
                "audioSessionId" to CubePlaybackService.currentAudioSessionId
            ) + liveAudioFeatures
        playbackEvents?.success(latestPlaybackState)
    }


    private fun startOutputVisualizer() {
        if (outputVisualizer != null) return
        val sessionId = CubePlaybackService.currentAudioSessionId
        if (sessionId <= 0) return
        try {
            val visualizer = Visualizer(sessionId)
            visualizer.captureSize = Visualizer.getCaptureSizeRange()[1]
            visualizer.setDataCaptureListener(object : Visualizer.OnDataCaptureListener {
                override fun onWaveFormDataCapture(
                    effect: Visualizer,
                    waveform: ByteArray,
                    samplingRate: Int
                ) = Unit

                override fun onFftDataCapture(
                    effect: Visualizer,
                    fft: ByteArray,
                    samplingRate: Int
                ) {
                    val features = analyzer.analyzeFft(fft, samplingRate)
                    liveAudioFeatures = features
                    latestPlaybackState = latestPlaybackState + features
                    playbackEvents?.success(latestPlaybackState)
                }
            }, Visualizer.getMaxCaptureRate().coerceAtLeast(1), false, true)
            visualizer.enabled = true
            outputVisualizer = visualizer
        } catch (_: Exception) {
            outputVisualizer = null
            liveAudioFeatures = AudioFeatureAnalyzer.silence()
        }
    }

    private fun stopOutputVisualizer() {
        try { outputVisualizer?.enabled = false } catch (_: Exception) {}
        try { outputVisualizer?.release() } catch (_: Exception) {}
        outputVisualizer = null
        analyzer.reset()
        liveAudioFeatures = AudioFeatureAnalyzer.silence()
    }

    override fun onDestroy() {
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
        playbackEvents = null

        // A permission dialog can outlive this Activity instance. Do not keep
        // a MethodChannel.Result that can never be completed by this instance.
        pendingLibraryResult?.let { pending ->
            runCatching {
                pending.error("ACTIVITY_DESTROYED", "Audio scan was interrupted; please try again.", null)
            }
        }
        pendingLibraryResult = null
        pendingVideoResult?.let { pending -> runCatching { pending.error("ACTIVITY_DESTROYED", "Video scan was interrupted; please try again.", null) } }
        pendingVideoResult = null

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
            val serviceIntent = Intent(this, CubePlaybackService::class.java)
            ContextCompat.startForegroundService(this, serviceIntent)
            val token = SessionToken(this, ComponentName(this, CubePlaybackService::class.java))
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
        if (!validHttps && !validMediaStore) {
            throw IllegalArgumentException("Only HTTPS streams and Android MediaStore audio URIs are supported")
        }
        return uri
    }

    private fun executePlaybackCommand(
        controller: MediaController,
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result
    ) {
        try {
            when (call.method) {
                "play" -> {
                    val uri = validatedPlaybackUri(call.argument<String>("uri")).toString()
                    val title = call.argument<String>("title") ?: "The Cube"
                    val artist = call.argument<String>("artist") ?: "Unknown artist"
                    val album = call.argument<String>("album") ?: "Unknown album"
                    val item = MediaItem.Builder()
                        .setUri(uri)
                        .setMediaMetadata(
                            androidx.media3.common.MediaMetadata.Builder()
                                .setTitle(title)
                                .setArtist(artist)
                                .setAlbumTitle(album)
                                .build()
                        )
                        .build()
                    controller.setMediaItem(item)
                    controller.prepare()
                    controller.play()
                }
                "queue" -> {
                    val tracks = call.argument<List<Map<String, String>>>("tracks")
                    if (tracks.isNullOrEmpty() || tracks.size > 500) {
                        result.error("INVALID_QUEUE", "Queue must contain between 1 and 500 tracks", null)
                        return
                    }
                    val items = tracks.map { track ->
                        val uri = validatedPlaybackUri(track["uri"])
                        MediaItem.Builder()
                            .setUri(uri)
                            .setMediaMetadata(
                                androidx.media3.common.MediaMetadata.Builder()
                                    .setTitle(track["title"] ?: "The Cube")
                                    .setArtist(track["artist"] ?: "Unknown artist")
                                    .setAlbumTitle(track["album"] ?: "Unknown album")
                                    .build()
                            )
                            .build()
                    }
                    val requestedStartIndex = call.argument<Int>("startIndex") ?: 0
                    if (requestedStartIndex !in items.indices) {
                        result.error("INVALID_QUEUE_INDEX", "Queue start index is outside the queue", null)
                        return
                    }
                    controller.setMediaItems(items, requestedStartIndex, 0L)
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
                "stop" -> controller.stop()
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

private class AudioFeatureAnalyzer {
    private var previousEnergy = 0.0
    private val smoothed = DoubleArray(5)
    private val smoothedSpectrum = DoubleArray(SPECTRUM_BANDS)

    @Synchronized
    fun analyze(samples: FloatArray, sampleRate: Int): Map<String, Double> {
        if (samples.isEmpty() || sampleRate <= 0) return silenceBands()
        val bands = arrayOf(40.0 to 120.0, 120.0 to 250.0, 250.0 to 1000.0,
            1000.0 to 4000.0, 4000.0 to minOf(12000.0, sampleRate / 2.0))
        val values = DoubleArray(5)
        for (band in bands.indices) {
            val low = bands[band].first
            val high = bands[band].second
            if (high <= low) continue
            var total = 0.0
            for (step in 0 until 8) {
                val frequency = low + (high - low) * step / 7.0
                val coefficient = 2.0 * cos(2.0 * PI * frequency / sampleRate)
                var q1 = 0.0
                var q2 = 0.0
                for (index in samples.indices) {
                    val window = 0.5 - 0.5 * cos(2.0 * PI * index /
                        (samples.size - 1).coerceAtLeast(1))
                    val q0 = coefficient * q1 - q2 + samples[index] * window
                    q2 = q1
                    q1 = q0
                }
                val power = (q1 * q1 + q2 * q2 - coefficient * q1 * q2).coerceAtLeast(0.0)
                total += kotlin.math.sqrt(power) / samples.size
            }
            val normalized = (kotlin.math.ln(1.0 + total * 2.4) / kotlin.math.ln(181.0))
                .coerceIn(0.0, 1.0)
            smoothed[band] = if (normalized > smoothed[band])
                smoothed[band] * 0.28 + normalized * 0.72
            else smoothed[band] * 0.82 + normalized * 0.18
            values[band] = smoothed[band]
        }
        val energy = kotlin.math.sqrt(samples.sumOf { (it * it).toDouble() } / samples.size)
            .coerceIn(0.0, 1.0)
        val beat = ((energy - previousEnergy) * 5.5).coerceIn(0.0, 1.0)
        previousEnergy = previousEnergy * 0.78 + energy * 0.22
        return mapOf("bass" to values[0], "lowMid" to values[1], "mid" to values[2],
            "highMid" to values[3], "treble" to values[4], "energy" to energy, "beat" to beat)
    }

    @Synchronized
    fun analyzeFft(fft: ByteArray, samplingRateMilliHz: Int): Map<String, Any> {
        if (fft.size < 8 || samplingRateMilliHz <= 0) return silence()
        val bins = fft.size / 2
        val nyquist = samplingRateMilliHz / 2000.0
        val ranges = arrayOf(
            40.0 to 120.0,
            120.0 to 250.0,
            250.0 to 1000.0,
            1000.0 to 4000.0,
            4000.0 to minOf(12000.0, nyquist)
        )
        val values = DoubleArray(5)
        for (band in ranges.indices) {
            val (lowHz, highHz) = ranges[band]
            if (highHz <= lowHz) continue
            val first = (lowHz / nyquist * bins).toInt().coerceIn(1, bins - 1)
            val last = (highHz / nyquist * bins).toInt().coerceIn(first + 1, bins)
            var power = 0.0
            var count = 0
            for (bin in first until last) {
                val real = fft[2 * bin].toInt()
                val imaginary = fft[2 * bin + 1].toInt()
                power += real * real + imaginary * imaginary
                count++
            }
            val rms = kotlin.math.sqrt(power / count.coerceAtLeast(1))
            val normalized = (kotlin.math.ln(1.0 + rms) / kotlin.math.ln(181.0))
                .coerceIn(0.0, 1.0)
            smoothed[band] = if (normalized > smoothed[band]) {
                smoothed[band] * 0.28 + normalized * 0.72
            } else {
                smoothed[band] * 0.82 + normalized * 0.18
            }
            values[band] = smoothed[band]
        }
        val spectrum = DoubleArray(SPECTRUM_BANDS)
        val minFrequency = 35.0
        val maxFrequency = minOf(16000.0, nyquist)
        if (maxFrequency > minFrequency) {
            val ratio = maxFrequency / minFrequency
            for (index in spectrum.indices) {
                val lowHz = minFrequency * Math.pow(ratio, index.toDouble() / SPECTRUM_BANDS)
                val highHz = minFrequency * Math.pow(ratio, (index + 1).toDouble() / SPECTRUM_BANDS)
                val first = (lowHz / nyquist * bins).toInt().coerceIn(1, bins - 1)
                val last = (highHz / nyquist * bins).toInt().coerceIn(first + 1, bins)
                var power = 0.0
                var count = 0
                for (bin in first until last) {
                    val real = fft[2 * bin].toInt()
                    val imaginary = fft[2 * bin + 1].toInt()
                    power += real * real + imaginary * imaginary
                    count++
                }
                val rms = kotlin.math.sqrt(power / count.coerceAtLeast(1))
                val normalized = (ln(1.0 + rms) / ln(181.0)).coerceIn(0.0, 1.0)
                smoothedSpectrum[index] = if (normalized > smoothedSpectrum[index]) {
                    smoothedSpectrum[index] * 0.32 + normalized * 0.68
                } else {
                    smoothedSpectrum[index] * 0.78 + normalized * 0.22
                }
                spectrum[index] = smoothedSpectrum[index]
            }
        }
        val energy = (values.sum() / values.size).coerceIn(0.0, 1.0)
        val beat = ((energy - previousEnergy) * 5.5).coerceIn(0.0, 1.0)
        previousEnergy = previousEnergy * 0.78 + energy * 0.22
        return mapOf(
            "bass" to values[0], "lowMid" to values[1], "mid" to values[2],
            "highMid" to values[3], "treble" to values[4],
            "energy" to energy, "beat" to beat,
            "spectrum" to spectrum.toList()
        )
    }

    @Synchronized
    fun reset() {
        previousEnergy = 0.0
        for (index in smoothed.indices) smoothed[index] = 0.0
        for (index in smoothedSpectrum.indices) smoothedSpectrum[index] = 0.0
    }

    private fun silenceBands(): Map<String, Double> = mapOf(
        "bass" to 0.0, "lowMid" to 0.0, "mid" to 0.0,
        "highMid" to 0.0, "treble" to 0.0,
        "energy" to 0.0, "beat" to 0.0
    )

    companion object {
        private const val SPECTRUM_BANDS = 48

        fun silence(): Map<String, Any> = mapOf(
            "bass" to 0.0, "lowMid" to 0.0, "mid" to 0.0,
            "highMid" to 0.0, "treble" to 0.0,
            "energy" to 0.0, "beat" to 0.0,
            "spectrum" to List(SPECTRUM_BANDS) { 0.0 }
        )
    }
}
