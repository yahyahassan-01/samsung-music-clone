package com.yahyahassan.samsung_music_clone

import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

object ArtworkLoader {
    private val pool = Executors.newFixedThreadPool(3)
    private val main = Handler(Looper.getMainLooper())

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "music/art").setMethodCallHandler { call, result ->
            if (call.method != "art") return@setMethodCallHandler result.notImplemented()
            val albumId = call.argument<Number>("albumId")!!.toLong()
            val trackId = call.argument<Number>("trackId")!!.toLong()
            val max = call.argument<Number>("maxSize")!!.toInt()
            pool.execute {
                val bytes = load(context, albumId, trackId, max)
                main.post { result.success(bytes) }
            }
        }
    }

    fun load(context: Context, albumId: Long, trackId: Long, max: Int): ByteArray? = attempt {
        val directory = File(context.cacheDir, "artwork").apply { mkdirs() }
        val file = File(directory, "${albumId}_$max.jpg")
        if (file.exists()) return@attempt file.readBytes()
        val track = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, trackId)
        val bitmap = attempt {
            if (Build.VERSION.SDK_INT >= 29) context.contentResolver.loadThumbnail(track, Size(max, max), null) else null
        } ?: attempt {
            context.contentResolver.query(
                MediaStore.Audio.Albums.EXTERNAL_CONTENT_URI, arrayOf(MediaStore.Audio.Albums.ALBUM_ART),
                "_id=?", arrayOf(albumId.toString()), null
            )?.use { c ->
                val path = if (c.moveToFirst()) c.getString(0) else null
                path?.let { decode(File(it).readBytes(), max) }
            }
        } ?: attempt {
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(context, track)
                retriever.embeddedPicture?.let { decode(it, max) }
            } finally {
                retriever.release()
            }
        } ?: return@attempt null
        val ratio = max.toFloat() / maxOf(bitmap.width, bitmap.height)
        val scaled = if (ratio < 1) Bitmap.createScaledBitmap(
            bitmap, maxOf(1, (bitmap.width * ratio).toInt()), maxOf(1, (bitmap.height * ratio).toInt()), true
        ) else bitmap
        val bytes = ByteArrayOutputStream().also { scaled.compress(Bitmap.CompressFormat.JPEG, 88, it) }.toByteArray()
        val temp = File.createTempFile("art", null, directory)
        temp.writeBytes(bytes)
        if (!temp.renameTo(file)) temp.delete()
        bytes
    }

    private fun decode(data: ByteArray, max: Int): Bitmap? {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(data, 0, data.size, options)
        options.inSampleSize = maxOf(1, maxOf(options.outWidth, options.outHeight) / max)
        options.inJustDecodeBounds = false
        return BitmapFactory.decodeByteArray(data, 0, data.size, options)
    }

    private fun <T> attempt(block: () -> T?): T? = try {
        block()
    } catch (e: Exception) {
        null
    }
}
