package com.example.hybrid_video_player

import android.content.Context
import android.view.View
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.flutter.plugin.platform.PlatformViewRegistry

/** HybridVideoPlayerPlugin */
class HybridVideoPlayerPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private val players = mutableMapOf<Int, ExoPlayer>()

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "hybrid_video_player")
        channel.setMethodCallHandler(this)
        context = flutterPluginBinding.applicationContext

        // Register platform view factory
        flutterPluginBinding.platformViewRegistry.registerViewFactory(
            "hybrid_video_player_view",
            HybridVideoPlayerViewFactory(flutterPluginBinding.binaryMessenger, players)
        )
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "create" -> {
                val dataSource = call.argument<String>("dataSource") ?: ""
                val autoPlay = call.argument<Boolean>("autoPlay") ?: false
                val looping = call.argument<Boolean>("looping") ?: false
                val volume = call.argument<Double>("volume")?.toFloat() ?: 1.0f
                val playbackSpeed = call.argument<Double>("playbackSpeed")?.toFloat() ?: 1.0f

                val player = ExoPlayer.Builder(context).build().apply {
                    val mediaItem = MediaItem.fromUri(dataSource)
                    setMediaItem(mediaItem)
                    this.volume = volume
                    this.playbackParameters = playbackParameters.withSpeed(playbackSpeed)
                    repeatMode = if (looping) Player.REPEAT_MODE_ONE else Player.REPEAT_MODE_OFF
                    prepare()
                    if (autoPlay) play()
                }

                val playerId = players.size
                players[playerId] = player

                // Set up event listeners
                player.addListener(object : Player.Listener {
                    override fun onPlaybackStateChanged(playbackState: Int) {
                        when (playbackState) {
                            Player.STATE_BUFFERING -> {
                                sendEvent(playerId, "bufferingStart", null)
                            }
                            Player.STATE_READY -> {
                                sendEvent(playerId, "bufferingEnd", null)
                                sendEvent(playerId, "initialized", mapOf(
                                    "duration" to player.duration
                                ))
                            }
                            Player.STATE_ENDED -> {
                                sendEvent(playerId, "completed", null)
                            }
                        }
                    }

                    override fun onIsPlayingChanged(isPlaying: Boolean) {
                        if (isPlaying) {
                            sendEvent(playerId, "playing", null)
                        } else {
                            sendEvent(playerId, "paused", null)
                        }
                    }
                })

                // Periodically send position updates
                player.addListener(object : Player.Listener {
                    override fun onPositionDiscontinuity(
                        oldPosition: Player.PositionInfo,
                        newPosition: Player.PositionInfo,
                        reason: Int
                    ) {
                        sendEvent(playerId, "position", player.currentPosition)
                    }
                })

                // Start position update timer
                val handler = android.os.Handler(android.os.Looper.getMainLooper())
                val positionUpdateRunnable = object : Runnable {
                    override fun run() {
                        if (players.containsKey(playerId)) {
                            sendEvent(playerId, "position", players[playerId]!!.currentPosition)
                            handler.postDelayed(this, 500) // Update every 500ms
                        }
                    }
                }
                handler.post(positionUpdateRunnable)

                result.success(playerId)
            }
            "initialize" -> {
                val playerId = call.argument<Int>("playerId") ?: -1
                val player = players[playerId]
                if (player != null) {
                    result.success(null)
                } else {
                    result.error("PLAYER_NOT_FOUND", "Player not found", null)
                }
            }
            "play" -> {
                val playerId = call.argument<Int>("playerId") ?: -1
                players[playerId]?.play()
                result.success(null)
            }
            "pause" -> {
                val playerId = call.argument<Int>("playerId") ?: -1
                players[playerId]?.pause()
                result.success(null)
            }
            "seekTo" -> {
                val playerId = call.argument<Int>("playerId") ?: -1
                val position = call.argument<Int>("position") ?: 0
                players[playerId]?.seekTo(position.toLong())
                result.success(null)
            }
            "setVolume" -> {
                val playerId = call.argument<Int>("playerId") ?: -1
                val volume = call.argument<Double>("volume")?.toFloat() ?: 1.0f
                players[playerId]?.volume = volume
                result.success(null)
            }
            "setPlaybackSpeed" -> {
                val playerId = call.argument<Int>("playerId") ?: -1
                val speed = call.argument<Double>("speed")?.toFloat() ?: 1.0f
                players[playerId]?.playbackParameters = 
                    players[playerId]?.playbackParameters?.withSpeed(speed)
                result.success(null)
            }
            "dispose" -> {
                val playerId = call.argument<Int>("playerId") ?: -1
                players[playerId]?.release()
                players.remove(playerId)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun sendEvent(playerId: Int, event: String, value: Any?) {
        val eventMap = mapOf(
            "playerId" to playerId,
            "event" to mapOf(
                "event" to event,
                "value" to value
            )
        )
        channel.invokeMethod("onEvent", eventMap)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        players.values.forEach { it.release() }
        players.clear()
    }
}

class HybridVideoPlayerViewFactory(
    private val messenger: io.flutter.plugin.common.BinaryMessenger,
    private val players: MutableMap<Int, ExoPlayer>
) : PlatformViewFactory(io.flutter.plugin.common.StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val creationParams = args as Map<*, *>?
        val playerId = creationParams?.get("playerId") as? Int ?: -1
        return HybridVideoPlayerView(context, viewId, players[playerId])
    }
}

class HybridVideoPlayerView(
    context: Context,
    viewId: Int,
    private val player: ExoPlayer?
) : PlatformView {
    private val playerView: androidx.media3.ui.PlayerView

    init {
        playerView = androidx.media3.ui.PlayerView(context).apply {
            this.player = player
            useController = false
        }
    }

    override fun getView(): View = playerView

    override fun dispose() {
        // Don't release player here, it's managed by the plugin
    }
}
