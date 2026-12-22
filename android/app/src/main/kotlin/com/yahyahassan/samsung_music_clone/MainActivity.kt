package com.yahyahassan.samsung_music_clone

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.os.Build
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

class MainActivity : AudioServiceActivity() {
    private var pending: MethodChannel.Result? = null
    private val permission
        get() = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_AUDIO
        else Manifest.permission.READ_EXTERNAL_STORAGE

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "music/library")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "permission" ->
                        if (checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) result.success(true)
                        else if (pending != null) result.success(false)
                        else {
                            pending = result
                            requestPermissions(arrayOf(permission), 1)
                        }
                    "scan" -> thread {
                        try {
                            val songs = scan()
                            runOnUiThread { result.success(songs) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("scan", e.message, null) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        WidgetBridge.register(this, flutterEngine.dartExecutor.binaryMessenger)
        EqualizerBridge.register(flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 1) return
        pending?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        pending = null
    }

    private fun scan(): List<Map<String, Any?>> {
        val columns = mutableListOf(
            "_id", "title", "artist", "album", "album_id", "duration",
            "date_added", "track", "year", "_data"
        )
        if (Build.VERSION.SDK_INT >= 30) columns.add("genre")
        val out = mutableListOf<Map<String, Any?>>()
        contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, columns.toTypedArray(),
            "is_music != 0", null, null
        )?.use { c ->
            fun text(name: String): String? {
                val i = c.getColumnIndex(name)
                return if (i < 0 || c.getType(i) == Cursor.FIELD_TYPE_NULL) null else c.getString(i)
            }
            fun number(name: String) = text(name)?.toLongOrNull() ?: 0L
            while (c.moveToNext()) {
                out.add(mapOf(
                    "id" to number("_id"), "title" to text("title"), "artist" to text("artist"),
                    "album" to text("album"), "albumId" to number("album_id"),
                    "duration" to number("duration"), "dateAdded" to number("date_added"),
                    "track" to number("track"), "year" to number("year"),
                    "path" to text("_data"), "genre" to text("genre")
                ))
            }
        }
        return out
    }
}
