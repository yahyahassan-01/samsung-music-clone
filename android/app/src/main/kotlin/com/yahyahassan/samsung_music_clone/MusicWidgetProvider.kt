package com.yahyahassan.samsung_music_clone

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Bundle
import android.view.KeyEvent
import android.widget.RemoteViews

class MusicWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { render(context, manager, it) }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        render(context, manager, id)
    }

    companion object {
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            manager.getAppWidgetIds(ComponentName(context, MusicWidgetProvider::class.java))
                .forEach { render(context, manager, it) }
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val prefs = context.getSharedPreferences("music_widget", Context.MODE_PRIVATE)
            val large = manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) >= 250
            val views = RemoteViews(context.packageName, if (large) R.layout.music_widget_large else R.layout.music_widget)
            views.setTextViewText(R.id.title, prefs.getString("title", "Music"))
            views.setTextViewText(R.id.artist, prefs.getString("artist", "Tap to open"))
            views.setImageViewResource(R.id.play, if (prefs.getBoolean("is_playing", false)) R.drawable.ic_pause else R.drawable.ic_play)
            val duration = prefs.getLong("duration_ms", 0)
            val progress = if (duration > 0) (prefs.getLong("position_ms", 0) * 1000 / duration).toInt() else 0
            views.setProgressBar(R.id.progress, 1000, progress.coerceIn(0, 1000), false)
            val art = prefs.getString("art_path", null)?.let { BitmapFactory.decodeFile(it) }
            if (art != null) views.setImageViewBitmap(R.id.art, art)
            else views.setImageViewResource(R.id.art, R.drawable.widget_art_placeholder)
            views.setOnClickPendingIntent(R.id.prev, media(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS))
            views.setOnClickPendingIntent(R.id.play, media(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE))
            views.setOnClickPendingIntent(R.id.next, media(context, KeyEvent.KEYCODE_MEDIA_NEXT))
            val open = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra("open_player", true)
            views.setOnClickPendingIntent(
                R.id.root,
                PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            )
            manager.updateAppWidget(id, views)
        }

        private fun media(context: Context, code: Int): PendingIntent {
            val intent = Intent(Intent.ACTION_MEDIA_BUTTON)
                .setClassName(context, "com.ryanheise.audioservice.MediaButtonReceiver")
                .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, code))
            return PendingIntent.getBroadcast(context, code, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }
    }
}
