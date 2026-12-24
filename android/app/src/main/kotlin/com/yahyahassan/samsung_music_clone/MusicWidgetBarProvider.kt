package com.yahyahassan.samsung_music_clone

import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import android.widget.RemoteViews

class MusicWidgetBarProvider : MusicWidgetBase(R.layout.widget_bar) {
    override fun bind(context: Context, views: RemoteViews, prefs: SharedPreferences, options: Bundle) {
        val size = (40 * context.resources.displayMetrics.density).toInt()
        views.setImageViewBitmap(R.id.art, Widgets.art(context, prefs.getString("art_path", null), size, size, size / 2f, 0))
        val title = prefs.getString("title", null)
        val artist = prefs.getString("artist", null)
        views.setTextViewText(R.id.title, if (title == null) "Music" else if (artist.isNullOrBlank()) title else "$title - $artist")
        views.setImageViewResource(R.id.shuffle, if (prefs.getBoolean("shuffle", false)) R.drawable.ic_shuffle_on else R.drawable.ic_shuffle)
        views.setImageViewResource(
            R.id.repeat,
            when (prefs.getInt("repeat", 0)) {
                1 -> R.drawable.ic_repeat_on
                2 -> R.drawable.ic_repeat_one
                else -> R.drawable.ic_repeat
            }
        )
        views.setOnClickPendingIntent(R.id.shuffle, command(context, "shuffle"))
        views.setOnClickPendingIntent(R.id.repeat, command(context, "repeat"))
    }
}
