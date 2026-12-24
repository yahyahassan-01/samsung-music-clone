package com.yahyahassan.samsung_music_clone

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.os.Bundle
import android.widget.RemoteViews

class MusicWidgetSmallProvider : MusicWidgetBase(R.layout.widget_small) {
    override fun bind(context: Context, views: RemoteViews, prefs: SharedPreferences, options: Bundle) {
        val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH).takeIf { it > 0 } ?: 160
        val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT).takeIf { it > 0 } ?: 160
        val scale = 500f / maxOf(w, h)
        val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        views.setImageViewBitmap(
            R.id.art,
            Widgets.art(context, prefs.getString("art_path", null), (w * scale).toInt(), (h * scale).toInt(), 24 * scale, if (night) 112 else 72)
        )
        val header = prefs.getString("album", null).takeUnless { it.isNullOrBlank() || it == "Unknown album" }
            ?: prefs.getString("artist", null) ?: "Music"
        views.setTextViewText(R.id.header, header)
        views.setTextViewText(R.id.title, prefs.getString("title", "Tap to open"))
    }
}
