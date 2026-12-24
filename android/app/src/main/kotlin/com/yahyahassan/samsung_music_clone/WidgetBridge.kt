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
    private var channel: MethodChannel? = null

    fun command(name: String) {
        channel?.invokeMethod("command", name)
    }

    fun register(activity: Activity, messenger: BinaryMessenger) {
        val context = activity.applicationContext
        val created = MethodChannel(messenger, "music/widget")
        channel = created
        created.setMethodCallHandler { call, result ->
            val prefs = context.getSharedPreferences("music_widget", Context.MODE_PRIVATE)
            when (call.method) {
                "update" -> {
                    val title = call.argument<String>("title")
                    val artist = call.argument<String>("artist")
                    val album = call.argument<String>("album")
                    val playing = call.argument<Boolean>("is_playing") ?: false
                    val shuffle = call.argument<Boolean>("shuffle") ?: false
                    val repeat = call.argument<Int>("repeat") ?: 0
                    val uri = call.argument<String>("uri")
                    val artUri = call.argument<String>("art_uri")
                    io.execute {
                        val edit = prefs.edit()
                            .putString("title", title).putString("artist", artist).putString("album", album)
                            .putBoolean("is_playing", playing).putBoolean("shuffle", shuffle).putInt("repeat", repeat)
                        if (uri != prefs.getString("uri", null) || prefs.getString("art_path", null) == null) {
                            edit.putString("uri", uri).putString("art_path", saveArt(context, uri, artUri))
                        }
                        edit.apply()
                        Widgets.refresh(context)
                    }
                    result.success(null)
                }
                "clear" -> {
                    io.execute {
                        prefs.edit().clear().apply()
                        File(context.filesDir, "widget_art.jpg").delete()
                        Widgets.refresh(context)
                    }
                    result.success(null)
                }
                "requestRefresh" -> {
                    io.execute { Widgets.refresh(context) }
                    result.success(null)
                }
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
        file.writeBytes(ArtworkLoader.load(context, albumId, trackId, 500)!!)
        file.path
    } catch (e: Exception) {
        null
    }
}
