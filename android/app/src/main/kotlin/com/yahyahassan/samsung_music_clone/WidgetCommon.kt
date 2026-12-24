package com.yahyahassan.samsung_music_clone

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.graphics.*

object Widgets {
    private const val SIDE = 224

    fun refresh(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, MusicWidgetProvider::class.java))
        if (ids.isNotEmpty()) MusicWidgetProvider().onUpdate(context, manager, ids)
    }

    fun art(path: String?, cardDp: Int): Bitmap? {
        val source = path?.let { BitmapFactory.decodeFile(it) } ?: return null
        val output = Bitmap.createBitmap(SIDE, SIDE, Bitmap.Config.ARGB_8888)
        val scale = SIDE.toFloat() / minOf(source.width, source.height)
        val matrix = Matrix()
        matrix.setScale(scale, scale)
        matrix.postTranslate((SIDE - source.width * scale) / 2, (SIDE - source.height * scale) / 2)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        paint.shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply { setLocalMatrix(matrix) }
        val radius = SIDE * 22f / cardDp
        Canvas(output).drawRoundRect(RectF(0f, 0f, SIDE.toFloat(), SIDE.toFloat()), radius, radius, paint)
        return output
    }
}
