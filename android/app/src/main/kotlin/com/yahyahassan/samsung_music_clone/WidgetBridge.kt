package com.yahyahassan.samsung_music_clone

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.*
import android.net.Uri
import android.os.Build
import android.util.Size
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
            when (call.method) {
                "update" -> {
                    val title = call.argument<String>("title")
                    val artist = call.argument<String>("artist")
                    val playing = call.argument<Boolean>("is_playing") ?: false
                    val position = call.argument<Number>("position_ms")?.toLong() ?: 0L
                    val duration = call.argument<Number>("duration_ms")?.toLong() ?: 0L
                    val uri = call.argument<String>("uri")
                    val artUri = call.argument<String>("art_uri")
                    io.execute {
                        val edit = prefs.edit()
                            .putString("title", title).putString("artist", artist)
                            .putBoolean("is_playing", playing)
                            .putLong("position_ms", position).putLong("duration_ms", duration)
                        if (uri != prefs.getString("uri", null)) {
                            edit.putString("uri", uri).putString("art_path", saveArt(context, uri, artUri))
                        }
                        edit.apply()
                        MusicWidgetProvider.refresh(context)
                    }
                    result.success(null)
                }
                "clear" -> {
                    io.execute {
                        prefs.edit().clear().apply()
                        File(context.filesDir, "widget_art.png").delete()
                        MusicWidgetProvider.refresh(context)
                    }
                    result.success(null)
                }
                "requestRefresh" -> {
                    io.execute { MusicWidgetProvider.refresh(context) }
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
        val source = if (Build.VERSION.SDK_INT >= 29) {
            context.contentResolver.loadThumbnail(Uri.parse(uri), Size(256, 256), null)
        } else {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            val art = Uri.parse(artUri)
            context.contentResolver.openInputStream(art)?.use { BitmapFactory.decodeStream(it, null, bounds) }
            val options = BitmapFactory.Options().apply {
                inSampleSize = maxOf(1, maxOf(bounds.outWidth, bounds.outHeight) / 256)
            }
            context.contentResolver.openInputStream(art)!!.use { BitmapFactory.decodeStream(it, null, options)!! }
        }
        val output = Bitmap.createBitmap(256, 256, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.drawRoundRect(RectF(0f, 0f, 256f, 256f), 36f, 36f, paint)
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        val side = minOf(source.width, source.height)
        val left = (source.width - side) / 2
        val top = (source.height - side) / 2
        canvas.drawBitmap(source, Rect(left, top, left + side, top + side), Rect(0, 0, 256, 256), paint)
        val file = File(context.filesDir, "widget_art.png")
        file.outputStream().use { output.compress(Bitmap.CompressFormat.PNG, 100, it) }
        file.path
    } catch (e: Exception) {
        null
    }
}
