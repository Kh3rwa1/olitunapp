package com.ol.itun

import android.app.Activity
import android.app.WallpaperManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayInputStream
import java.io.IOException
import kotlin.concurrent.thread

/** Lets the app set the moving wallpaper, or a picture where that is missing. */
class WallpaperChannel(private val activity: Activity, messenger: BinaryMessenger) {
    init {
        MethodChannel(messenger, "olitun/wallpaper").setMethodCallHandler(::onCall)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "live" -> result.success(setLive(call))
            "still" -> setStill(call.arguments as ByteArray, result)
            else -> result.notImplemented()
        }
    }

    /** "changed", "opened" (Android asks the person), or "unavailable". */
    private fun setLive(call: MethodCall): String {
        if (!activity.packageManager.hasSystemFeature(PackageManager.FEATURE_LIVE_WALLPAPER)) {
            return "unavailable"
        }
        OlitunWallpaperService.settings(activity).edit()
            .putString("text", call.argument("text"))
            .putString("font", call.argument("font"))
            .putString("scene", call.argument("scene"))
            .putInt("paper", call.argument<Number>("paper")!!.toInt())
            .putInt("ink", call.argument<Number>("ink")!!.toInt())
            .putLong("saved", System.currentTimeMillis())
            .apply()
        val ours = ComponentName(activity, OlitunWallpaperService::class.java)
        if (WallpaperManager.getInstance(activity).wallpaperInfo?.component == ours) {
            return "changed"
        }
        return try {
            activity.startActivity(
                Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER)
                    .putExtra(WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT, ours),
            )
            "opened"
        } catch (_: ActivityNotFoundException) {
            "unavailable"
        } catch (_: SecurityException) {
            "unavailable"
        }
    }

    private fun setStill(picture: ByteArray, result: MethodChannel.Result) {
        thread {
            val done = try {
                WallpaperManager.getInstance(activity).setStream(ByteArrayInputStream(picture))
                true
            } catch (_: IOException) {
                false
            } catch (_: SecurityException) {
                false
            }
            activity.runOnUiThread { result.success(done) }
        }
    }
}
