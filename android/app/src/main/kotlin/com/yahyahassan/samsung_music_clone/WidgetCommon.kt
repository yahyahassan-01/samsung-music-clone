package com.yahyahassan.samsung_music_clone

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.*
import android.os.Bundle
import android.view.KeyEvent
import android.widget.RemoteViews

private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

abstract class MusicWidgetBase(private val layout: Int) : AppWidgetProvider() {
    protected abstract fun bind(context: Context, views: RemoteViews, prefs: SharedPreferences, options: Bundle)

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val prefs = context.getSharedPreferences("music_widget", Context.MODE_PRIVATE)
        for (id in ids) {
            val views = RemoteViews(context.packageName, layout)
            views.setImageViewResource(R.id.play, if (prefs.getBoolean("is_playing", false)) R.drawable.ic_pause else R.drawable.ic_play)
            views.setOnClickPendingIntent(R.id.prev, media(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS))
            views.setOnClickPendingIntent(R.id.play, media(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE))
            views.setOnClickPendingIntent(R.id.next, media(context, KeyEvent.KEYCODE_MEDIA_NEXT))
            val open = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra("open_player", true)
            views.setOnClickPendingIntent(R.id.root, PendingIntent.getActivity(context, 0, open, FLAGS))
            bind(context, views, prefs, manager.getAppWidgetOptions(id))
            manager.updateAppWidget(id, views)
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        onUpdate(context, manager, intArrayOf(id))
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == "widget.shuffle" || action == "widget.repeat") WidgetBridge.command(action.removePrefix("widget."))
        else super.onReceive(context, intent)
    }

    protected fun command(context: Context, name: String): PendingIntent =
        PendingIntent.getBroadcast(context, 0, Intent(context, javaClass).setAction("widget.$name"), FLAGS)

    private fun media(context: Context, code: Int): PendingIntent {
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON)
            .setClassName(context, "com.ryanheise.audioservice.MediaButtonReceiver")
            .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, code))
        return PendingIntent.getBroadcast(context, code, intent, FLAGS)
    }
}

object Widgets {
    fun refresh(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        listOf(MusicWidgetSmallProvider(), MusicWidgetBarProvider()).forEach {
            val ids = manager.getAppWidgetIds(ComponentName(context, it.javaClass))
            if (ids.isNotEmpty()) it.onUpdate(context, manager, ids)
        }
    }

    fun art(context: Context, path: String?, width: Int, height: Int, radius: Float, wash: Int): Bitmap {
        val source = path?.let { BitmapFactory.decodeFile(it) }
        val output = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        val area = RectF(0f, 0f, width.toFloat(), height.toFloat())
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        paint.color = context.getColor(R.color.widget_accent)
        if (source != null) {
            val scale = maxOf(width.toFloat() / source.width, height.toFloat() / source.height)
            val matrix = Matrix()
            matrix.setScale(scale, scale)
            matrix.postTranslate((width - source.width * scale) / 2, (height - source.height * scale) / 2)
            paint.shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply { setLocalMatrix(matrix) }
            paint.color = Color.BLACK
        }
        canvas.drawRoundRect(area, radius, radius, paint)
        if (wash > 0) {
            paint.shader = null
            paint.color = source?.let { dominant(it) } ?: context.getColor(R.color.widget_accent)
            paint.alpha = wash
            canvas.drawRoundRect(area, radius, radius, paint)
        }
        return output
    }

    private fun dominant(source: Bitmap): Int {
        val small = Bitmap.createScaledBitmap(source, 24, 24, true)
        val buckets = HashMap<Int, FloatArray>()
        val hsv = FloatArray(3)
        for (x in 0 until 24) for (y in 0 until 24) {
            val c = small.getPixel(x, y)
            Color.colorToHSV(c, hsv)
            val weight = 0.15f + hsv[1] * hsv[2]
            val key = (Color.red(c) shr 5 shl 6) or (Color.green(c) shr 5 shl 3) or (Color.blue(c) shr 5)
            val b = buckets.getOrPut(key) { FloatArray(4) }
            b[0] += weight
            b[1] += Color.red(c) * weight
            b[2] += Color.green(c) * weight
            b[3] += Color.blue(c) * weight
        }
        val best = buckets.values.maxByOrNull { it[0] }!!
        return Color.rgb((best[1] / best[0]).toInt(), (best[2] / best[0]).toInt(), (best[3] / best[0]).toInt())
    }
}
