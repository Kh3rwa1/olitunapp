package com.ol.itun

import android.content.Context
import android.content.SharedPreferences
import android.graphics.Canvas
import android.graphics.Typeface
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder

/** The moving wallpaper. It draws only while the wallpaper can be seen. */
class OlitunWallpaperService : WallpaperService() {
    override fun onCreateEngine(): Engine = ArtEngine()

    private inner class ArtEngine : Engine(), SharedPreferences.OnSharedPreferenceChangeListener {
        private val handler = Handler(Looper.getMainLooper())
        private val frame = Runnable { drawFrame() }
        private val settings = settings(this@OlitunWallpaperService)
        private var art: WallpaperArt? = null
        private var wokeAt = 0L

        override fun onCreate(holder: SurfaceHolder) {
            super.onCreate(holder)
            settings.registerOnSharedPreferenceChangeListener(this)
        }

        override fun onDestroy() {
            settings.unregisterOnSharedPreferenceChangeListener(this)
            handler.removeCallbacks(frame)
            super.onDestroy()
        }

        override fun onSharedPreferenceChanged(prefs: SharedPreferences?, key: String?) {
            // Called once for every value that changed: draw after the last.
            art = null
            wokeAt = SystemClock.elapsedRealtime()
            handler.removeCallbacks(frame)
            if (isVisible) handler.post(frame)
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            super.onSurfaceChanged(holder, format, width, height)
            art = null
        }

        override fun onSurfaceRedrawNeeded(holder: SurfaceHolder) {
            super.onSurfaceRedrawNeeded(holder)
            drawFrame()
        }

        override fun onVisibilityChanged(visible: Boolean) {
            handler.removeCallbacks(frame)
            if (!visible) return
            // The words are written again every time the phone wakes up.
            wokeAt = SystemClock.elapsedRealtime()
            drawFrame()
        }

        override fun onSurfaceDestroyed(holder: SurfaceHolder) {
            handler.removeCallbacks(frame)
            super.onSurfaceDestroyed(holder)
        }

        private fun drawFrame() {
            handler.removeCallbacks(frame)
            val holder = surfaceHolder
            val size = holder.surfaceFrame
            if (size.width() <= 0 || size.height() <= 0) return
            val picture = art ?: load(size.width(), size.height()).also { art = it }
            val now = SystemClock.elapsedRealtime()
            val intro = (now - wokeAt) / 1000.0
            var canvas: Canvas? = null
            try {
                canvas = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    holder.lockHardwareCanvas()
                } else {
                    holder.lockCanvas()
                }
                if (canvas != null) picture.draw(canvas, now / 1000.0, intro)
            } catch (_: IllegalStateException) {
                // The surface went away between two frames.
            } finally {
                if (canvas != null) {
                    try {
                        holder.unlockCanvasAndPost(canvas)
                    } catch (_: IllegalStateException) {
                    }
                }
            }
            // With battery saver on, the picture stands still once it is written.
            val power = getSystemService(Context.POWER_SERVICE) as PowerManager
            if (isVisible && (intro < picture.introSeconds || !power.isPowerSaveMode)) {
                handler.postDelayed(frame, FRAME_MS)
            }
        }

        private fun load(width: Int, height: Int): WallpaperArt {
            val font = settings.getString("font", null)
            val typeface = try {
                Typeface.createFromAsset(assets, "flutter_assets/$font")
            } catch (_: RuntimeException) {
                Typeface.DEFAULT
            }
            return WallpaperArt(
                text = settings.getString("text", null) ?: "ᱡᱚᱦᱟᱨ",
                typeface = typeface,
                paper = settings.getInt("paper", 0xFFD8EBDA.toInt()),
                ink = settings.getInt("ink", 0xFF064B36.toInt()),
                scene = settings.getString("scene", null) ?: "petals",
                w = width.toFloat(),
                h = height.toFloat(),
            )
        }
    }

    companion object {
        private const val FRAME_MS = 33L

        fun settings(context: Context): SharedPreferences =
            context.getSharedPreferences("olitun_wallpaper", Context.MODE_PRIVATE)
    }
}
