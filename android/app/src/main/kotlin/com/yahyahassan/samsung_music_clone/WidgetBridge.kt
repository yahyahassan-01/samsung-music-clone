package com.yahyahassan.samsung_music_clone

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

object WidgetBridge {
    private val io = Executors.newSingleThreadExecutor()

    fun register(activity: Activity, messenger: BinaryMessenger) {
        val context = activity.applicationContext
        MethodChannel(messenger, "music/widget").setMethodCallHandler { call, result ->
            val prefs = context.getSharedPreferences("music_widget", Context.MODE_PRIVATE)
            fun apply(block: () -> Unit) {
                io.execute {
                    block()
                    Widgets.refresh(context)
                }
                result.success(null)
            }
            when (call.method) {
                "update" -> apply {
                    val uri = call.argument<String>("uri")
                    val edit = prefs.edit()
                        .putString("title", call.argument<String>("title"))
                        .putString("artist", call.argument<String>("artist"))
                        .putBoolean("is_playing", call.argument<Boolean>("is_playing") ?: false)
                        .putLong("position_ms", call.argument<Number>("position_ms")?.toLong() ?: 0L)
                        .putLong("duration_ms", call.argument<Number>("duration_ms")?.toLong() ?: 0L)
                    if (uri != prefs.getString("uri", null) || prefs.getString("art_path", null) == null) {
                        edit.putString("uri", uri).putString("art_path", saveArt(context, uri, call.argument<String>("art_uri")))
                    }
                    edit.apply()
                }
                "appearance" -> apply { prefs.edit().putInt("appearance", call.argument<Int>("mode") ?: 0).apply() }
                "clear" -> apply {
                    val mode = prefs.getInt("appearance", 0)
                    prefs.edit().clear().putInt("appearance", mode).apply()
                }
                "requestRefresh" -> apply {}
                "consumeOpen" -> {
                    val intent = activity.intent
                    val open = intent.getBooleanExtra("open_player", false) &&
                        intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0
                    intent.removeExtra("open_player")
                    result.success(open)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun saveArt(context: Context, uri: String?, artUri: String?): String? = try {
        val trackId = Uri.parse(uri).lastPathSegment!!.toLong()
        val albumId = Uri.parse(artUri).lastPathSegment!!.toLong()
        val file = File(context.filesDir, "widget_art.jpg")
        file.writeBytes(ArtworkLoader.load(context, albumId, trackId, 320)!!)
        file.path
    } catch (e: Exception) {
        null
    }
}
