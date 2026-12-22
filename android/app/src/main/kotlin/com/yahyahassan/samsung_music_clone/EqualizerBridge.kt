package com.yahyahassan.samsung_music_clone

import android.media.audiofx.Equalizer
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

object EqualizerBridge {
    private var equalizer: Equalizer? = null

    private fun release() {
        equalizer?.release()
        equalizer = null
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "music/equalizer").setMethodCallHandler { call, result ->
            try {
                if (call.method == "setSession") {
                    release()
                    equalizer = Equalizer(0, call.argument<Int>("id")!!)
                    result.success(true)
                    return@setMethodCallHandler
                }
                if (call.method == "release") {
                    release()
                    result.success(null)
                    return@setMethodCallHandler
                }
                val eq = equalizer
                if (eq == null) {
                    result.error("equalizer", "No session", null)
                    return@setMethodCallHandler
                }
                val bands = 0 until eq.numberOfBands.toInt()
                result.success(when (call.method) {
                    "getBandCount" -> bands.count()
                    "getBandFrequencies" -> bands.map { eq.getCenterFreq(it.toShort()) / 1000 }
                    "getLevels" -> bands.map { eq.getBandLevel(it.toShort()).toInt() }
                    "getLevelRange" -> eq.bandLevelRange.map { it.toInt() }
                    "getPresets" -> (0 until eq.numberOfPresets.toInt()).map { eq.getPresetName(it.toShort()) }
                    "setBandLevel" -> {
                        eq.setBandLevel(call.argument<Int>("band")!!.toShort(), call.argument<Int>("level")!!.toShort())
                        null
                    }
                    "usePreset" -> {
                        eq.usePreset(call.argument<Int>("index")!!.toShort())
                        null
                    }
                    "setEnabled" -> {
                        eq.enabled = call.argument<Boolean>("enabled")!!
                        null
                    }
                    else -> return@setMethodCallHandler result.notImplemented()
                })
            } catch (e: Exception) {
                result.error("equalizer", e.message, null)
            }
        }
    }
}
