package com.yahyahassan.samsung_music_clone

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.os.Bundle
import android.util.TypedValue
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews

private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

class MusicWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            try {
                manager.updateAppWidget(id, build(context, manager.getAppWidgetOptions(id)))
            } catch (e: Throwable) {
                android.util.Log.e("MusicWidget", "update failed", e)
                val views = RemoteViews(context.packageName, R.layout.widget_fallback)
                views.setOnClickPendingIntent(R.id.root, open(context))
                manager.updateAppWidget(id, views)
            }
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        onUpdate(context, manager, intArrayOf(id))
    }

    private fun build(context: Context, options: Bundle): RemoteViews {
        val prefs = context.getSharedPreferences("music_widget", Context.MODE_PRIVATE)
        val views = RemoteViews(context.packageName, R.layout.widget_square)
        val density = context.resources.displayMetrics.density
        val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH).takeIf { it > 0 } ?: 110
        val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT).takeIf { it > 0 } ?: 110
        val side = minOf(w, h)
        val x = ((w - side) / 2 * density).toInt()
        val y = ((h - side) / 2 * density).toInt()
        views.setViewPadding(R.id.root, x, y, x, y)

        val size = if (side < 180) 0 else if (side < 270) 1 else 2
        val button = (intArrayOf(4, 8, 12)[size] * density).toInt()
        val edge = (intArrayOf(8, 14, 20)[size] * density).toInt()
        views.setViewPadding(R.id.panel, edge, edge, edge, edge)
        views.setTextViewTextSize(R.id.title, TypedValue.COMPLEX_UNIT_SP, floatArrayOf(13f, 17f, 22f)[size])
        views.setTextViewTextSize(R.id.artist, TypedValue.COMPLEX_UNIT_SP, floatArrayOf(11f, 13f, 16f)[size])

        val mode = prefs.getInt("appearance", 0)
        val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val dark = mode == 2 || (mode == 0 && night)
        val text = if (dark) Color.WHITE else Color.rgb(23, 23, 26)
        views.setImageViewResource(R.id.card, if (dark) R.drawable.widget_card_dark else R.drawable.widget_card_light)
        views.setImageViewResource(R.id.scrim, if (dark) R.drawable.widget_scrim_dark else R.drawable.widget_scrim_light)

        val art = Widgets.art(prefs.getString("art_path", null), side)
        if (art != null) views.setImageViewBitmap(R.id.art, art)
        views.setViewVisibility(R.id.art, if (art != null) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.scrim, if (art != null) View.VISIBLE else View.GONE)

        views.setTextViewText(R.id.title, prefs.getString("title", null) ?: "Music")
        views.setTextViewText(R.id.artist, prefs.getString("artist", null) ?: "Tap to open")
        views.setTextColor(R.id.title, text)
        views.setTextColor(R.id.artist, text)
        views.setImageViewResource(R.id.play, if (prefs.getBoolean("is_playing", false)) R.drawable.ic_pause else R.drawable.ic_play)
        val keys = mapOf(
            R.id.prev to KeyEvent.KEYCODE_MEDIA_PREVIOUS,
            R.id.play to KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
            R.id.next to KeyEvent.KEYCODE_MEDIA_NEXT
        )
        for ((view, code) in keys) {
            views.setInt(view, "setColorFilter", text)
            views.setViewPadding(view, button, button, button, button)
            val intent = Intent(Intent.ACTION_MEDIA_BUTTON)
                .setClassName(context, "com.ryanheise.audioservice.MediaButtonReceiver")
                .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, code))
            views.setOnClickPendingIntent(view, PendingIntent.getBroadcast(context, code, intent, FLAGS))
        }

        val duration = prefs.getLong("duration_ms", 0)
        val progress = if (duration > 0) (prefs.getLong("position_ms", 0) * 1000 / duration).toInt() else 0
        views.setProgressBar(R.id.progress, 1000, progress.coerceIn(0, 1000), false)
        views.setOnClickPendingIntent(R.id.root, open(context))
        return views
    }

    private fun open(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra("open_player", true)
        return PendingIntent.getActivity(context, 0, intent, FLAGS)
    }
}
