package com.ol.itun

import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

private const val LINE_HEIGHT = 1.18f
private const val WHITE = 0xFFFFFFFF.toInt()

/**
 * Draws the wallpaper at one moment: the same picture, with the same numbers,
 * as lib/features/wallpaper/presentation/wallpaper_art.dart. Change both
 * together. Sizes are in units of a phone 360 wide.
 */
class WallpaperArt(
    private val text: String,
    private val typeface: Typeface,
    private val paper: Int,
    private val ink: Int,
    private val scene: String,
    private val w: Float,
    private val h: Float,
) {
    private class Letter(val text: String, val x: Float, val y: Float, val width: Float)

    private val u = w / 360f
    private val cy = h * 0.45f
    private val night = luminance(paper) < luminance(ink)
    private val words = Paint(Paint.ANTI_ALIAS_FLAG).also { it.typeface = typeface }
    private val letters = ArrayList<Letter>()
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val line = Paint(Paint.ANTI_ALIAS_FLAG).also {
        it.style = Paint.Style.STROKE
        it.strokeCap = Paint.Cap.ROUND
    }
    private val path = Path()
    private val background = Paint().also {
        it.shader = LinearGradient(
            0f, 0f, 0f, h,
            lerp(paper, WHITE, if (night) 0.06f else 0.35f),
            mix(if (night) 0.1f else 0.16f),
            Shader.TileMode.CLAMP,
        )
    }
    private val glow = Paint(Paint.ANTI_ALIAS_FLAG).also {
        it.shader = RadialGradient(
            w / 2, cy, w * 0.62f, fade(ink, 0.2f), fade(ink, 0f), Shader.TileMode.CLAMP,
        )
    }

    /** Seconds until every letter is written. */
    val introSeconds: Float

    init {
        layOutWords()
        introSeconds = 0.3f + letters.size * 0.09f + 0.7f
    }

    private fun mix(amount: Float) = lerp(paper, ink, amount)

    // Words

    private fun widthOf(line: String): Float {
        words.textSize = 100f
        return words.measureText(line) / 100f
    }

    private fun layOutWords() {
        val all = text.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
        var lines = listOf<String>()
        var size = 0f
        for (from in all.indices) {
            for (to in from + 1..all.size) {
                val limit = widthOf(all.subList(from, to).joinToString(" ")) + 1e-4f
                val tried = ArrayList<String>()
                for (word in all) {
                    val longer = if (tried.isEmpty()) word else tried.last() + " " + word
                    if (tried.isNotEmpty() && widthOf(longer) <= limit) {
                        tried[tried.size - 1] = longer
                    } else {
                        tried.add(word)
                    }
                }
                val widest = tried.maxOf { widthOf(it) }
                if (widest <= 0f) continue
                val fits = min(
                    min(w * 0.78f / widest, h * 0.34f / (tried.size * LINE_HEIGHT)),
                    w * 0.3f,
                )
                if (fits > size) {
                    size = fits
                    lines = tried
                }
            }
        }
        for ((i, one) in lines.withIndex()) {
            val left = (w - widthOf(one) * size) / 2
            val middle = cy + (i - (lines.size - 1) / 2f) * size * LINE_HEIGHT
            var at = 0
            while (at < one.length) {
                val next = at + Character.charCount(one.codePointAt(at))
                val letter = one.substring(at, next)
                if (letter != " ") {
                    // Measured up to and with this letter, so the font's kerning counts.
                    val end = widthOf(one.substring(0, next)) * size
                    val width = widthOf(letter) * size
                    letters.add(Letter(letter, left + end - width, middle, width))
                }
                at = next
            }
        }
        words.textSize = size
    }

    private fun drawWords(canvas: Canvas, time: Double, intro: Double) {
        if (letters.isEmpty()) return
        val metrics = words.fontMetrics
        val baseline = -(metrics.ascent + metrics.descent) / 2
        // A band of light crosses the words every eight seconds.
        val sweep = ((time % 8) / 1.6).toFloat()
        val shine = intro >= introSeconds && sweep < 1
        if (shine) canvas.saveLayer(0f, 0f, w, h, null)
        for ((i, l) in letters.withIndex()) {
            val k = ((intro - 0.3 - i * 0.09) / 0.7).coerceIn(0.0, 1.0)
            if (k == 0.0) continue
            val ease = (1 - (1 - k).pow(3)).toFloat()
            val float = sin(time * 0.9 + i * 0.7).toFloat() * 2.2f * u
            canvas.save()
            canvas.translate(l.x + l.width / 2, l.y + float + (1 - ease) * 26 * u)
            canvas.scale(0.7f + 0.3f * ease, 0.7f + 0.3f * ease)
            words.color = fade(ink, ease)
            canvas.drawText(l.text, -l.width / 2, baseline, words)
            canvas.restore()
        }
        if (shine) {
            val x = -0.3f * w + sweep * 1.6f * w
            val light = lerp(ink, WHITE, if (night) 0.85f else 0.3f)
            fill.shader = LinearGradient(
                x - 60 * u, cy - 20 * u, x + 60 * u, cy + 20 * u,
                intArrayOf(fade(light, 0f), light, fade(light, 0f)),
                floatArrayOf(0f, 0.5f, 1f),
                Shader.TileMode.CLAMP,
            )
            fill.color = WHITE
            fill.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_ATOP)
            canvas.drawRect(0f, 0f, w, h, fill)
            fill.xfermode = null
            fill.shader = null
            canvas.restore()
        }
    }

    // Scenes

    /** [time] moves the scene. [intro] is seconds since the phone woke up. */
    fun draw(canvas: Canvas, time: Double, intro: Double) {
        canvas.drawRect(0f, 0f, w, h, background)
        when (scene) {
            "stars" -> drawStars(canvas, time)
            "waves" -> drawWaves(canvas, time)
            "rays" -> drawRays(canvas, time)
            else -> drawPetals(canvas, time)
        }
        drawWords(canvas, time, intro)
    }

    private fun drawLeaf(canvas: Canvas, length: Float, width: Float, color: Int) {
        path.reset()
        path.moveTo(0f, 0f)
        path.cubicTo(length * 0.3f, -width, length * 0.8f, -width * 0.8f, length, 0f)
        path.cubicTo(length * 0.8f, width * 0.5f, length * 0.3f, width * 0.7f, 0f, 0f)
        path.close()
        fill.color = color
        canvas.drawPath(path, fill)
    }

    private fun drawBranch(canvas: Canvas, x: Float, y: Float, angle: Float, time: Double) {
        canvas.save()
        canvas.translate(x, y)
        canvas.rotate(degrees(angle))
        // Each piece bends a little more than the one below it, like a twig.
        for (j in 0 until 9) {
            val sway = sin(time * 0.7 + x + j * 0.35).toFloat() * 0.018f
            canvas.rotate(degrees(0.075f + sway))
            line.color = fade(ink, 0.5f)
            line.strokeWidth = 1.6f * u
            canvas.drawLine(0f, 0f, 26 * u, 0f, line)
            canvas.translate(26 * u, 0f)
            val long = (46 - j * 3.4f) * u
            for (side in intArrayOf(-1, 1)) {
                canvas.save()
                canvas.rotate(degrees(side * (0.85f - j * 0.03f) + sway * 3))
                val strong = (j % 2 == 0) == (side > 0)
                drawLeaf(canvas, long, long * 0.3f, mix(if (strong) 0.42f else 0.28f))
                line.color = mix(0.14f)
                line.strokeWidth = 0.8f * u
                canvas.drawLine(0f, 0f, long * 0.8f, 0f, line)
                canvas.restore()
            }
        }
        fill.color = mix(0.75f)
        canvas.drawCircle(4 * u, 0f, 5 * u, fill)
        canvas.restore()
    }

    private fun drawPetals(canvas: Canvas, time: Double) {
        drawBranch(canvas, -14 * u, h * 0.98f, -1.5f, time)
        drawBranch(canvas, w + 14 * u, h * 0.02f, 1.64f, time)
        for (i in 0 until 20) {
            val near = hash(i, 1).toFloat()
            val long = (9 + near * 13) * u
            val fall = hash(i, 2) + time * (0.018 + near * 0.022)
            val y = (fall - floor(fall)).toFloat() * (h + 60 * u) - 30 * u
            val x = hash(i, 3).toFloat() * w +
                sin(time * 0.6 + hash(i, 4) * 6.28).toFloat() * 26 * u
            canvas.save()
            canvas.translate(x, y)
            canvas.rotate(degrees((hash(i, 5) * 6.28 + time * (0.15 + near * 0.3)).toFloat()))
            // Turning over while it falls.
            canvas.scale(1f, 0.35f + 0.65f * abs(cos(time * 0.8 + i)).toFloat())
            drawLeaf(canvas, long, long * 0.42f, fade(ink, 0.14f + near * 0.3f))
            canvas.restore()
        }
    }

    private fun drawStar(canvas: Canvas, x: Float, y: Float, r: Float) {
        val c = r * 0.1f
        path.reset()
        path.moveTo(x, y - r)
        path.quadTo(x + c, y - c, x + r, y)
        path.quadTo(x + c, y + c, x, y + r)
        path.quadTo(x - c, y + c, x - r, y)
        path.quadTo(x - c, y - c, x, y - r)
        path.close()
        canvas.drawPath(path, fill)
    }

    private fun drawHill(canvas: Canvas, top: Float, rise: Float, phase: Double, amount: Float) {
        path.reset()
        path.moveTo(0f, h)
        for (i in 0..24) {
            val x = i / 24.0
            val y = sin(x * 4.2 + phase) * 0.6 + sin(x * 9 + phase * 2) * 0.25
            path.lineTo((x * w).toFloat(), h * top - y.toFloat() * rise * u)
        }
        path.lineTo(w, h)
        path.close()
        fill.color = mix(amount)
        canvas.drawPath(path, fill)
    }

    private fun drawStars(canvas: Canvas, time: Double) {
        canvas.drawCircle(w / 2, cy, w * 0.62f, glow)
        for (i in 0 until 70) {
            val blink = sin(time * (0.5 + hash(i, 3)) + hash(i, 4) * 6.28).toFloat()
            fill.color = fade(ink, 0.18f + 0.5f * blink * blink)
            canvas.drawCircle(
                hash(i, 1).toFloat() * w,
                hash(i, 2).toFloat() * h * 0.84f,
                (0.7f + hash(i, 5).toFloat() * 1.3f) * u,
                fill,
            )
        }
        fill.color = fade(ink, 0.75f)
        for (i in 0 until 11) {
            val blink = sin(time * 0.7 + i * 1.9).toFloat()
            val high = hash(i, 12).toFloat()
            // Above and below the words, not behind them.
            val y = if (i % 2 == 0) 0.06f + high * 0.2f else 0.62f + high * 0.18f
            val r = (5 + hash(i, 13).toFloat() * 8) * u * (0.65f + 0.35f * blink)
            drawStar(canvas, hash(i, 11).toFloat() * w, y * h, r)
        }
        // One falling star every eleven seconds.
        val shot = ((time % 11) / 0.9).toFloat()
        if (shot < 1) {
            val n = floor(time / 11).toInt()
            val headX = (0.1f + hash(n, 21).toFloat() * 0.5f) * w + 150 * shot * u
            val headY = h * 0.08f + 84 * shot * u
            val long = u * min(shot * 2, 1f)
            line.strokeWidth = 2 * u
            line.color = WHITE
            line.shader = LinearGradient(
                headX - 75 * long, headY - 42 * long, headX, headY,
                fade(ink, 0f), fade(ink, 1 - shot * 0.6f), Shader.TileMode.CLAMP,
            )
            canvas.drawLine(headX - 75 * long, headY - 42 * long, headX, headY, line)
            line.shader = null
        }
        drawHill(canvas, 0.86f, 34f, 0.6, if (night) 0.16f else 0.3f)
        drawHill(canvas, 0.92f, 26f, 3.1, if (night) 0.26f else 0.5f)
    }

    private fun drawWaves(canvas: Canvas, time: Double) {
        fill.color = mix(0.1f)
        canvas.drawCircle(w / 2, cy, w * 0.38f + sin(time * 0.5).toFloat() * 3 * u, fill)
        line.color = mix(0.3f)
        line.strokeWidth = 1.2f * u
        canvas.drawCircle(w / 2, cy, w * 0.455f + sin(time * 0.5 - 0.6).toFloat() * 4 * u, line)
        for (k in 0 until 6) {
            val top = h * (0.66f + k * 0.058f)
            path.reset()
            path.moveTo(0f, h)
            for (i in 0..30) {
                val x = i / 30.0
                val y = sin(x * (5 + k * 0.6) + time * (0.5 + k * 0.08) + k * 1.7) * 11 +
                    sin(x * 11 - time * 0.4 + k) * 3.5
                path.lineTo((x * w).toFloat(), top + y.toFloat() * u)
            }
            path.lineTo(w, h)
            path.close()
            fill.color = mix(0.14f + k * 0.1f)
            canvas.drawPath(path, fill)
        }
    }

    private fun drawRays(canvas: Canvas, time: Double) {
        val far = sqrt(w * w + h * h)
        canvas.save()
        canvas.translate(w / 2, cy)
        canvas.save()
        canvas.rotate(degrees((time * 0.04).toFloat()))
        path.reset()
        path.moveTo(0f, 0f)
        path.lineTo(far, -far * 0.0985f)
        path.lineTo(far, far * 0.0985f)
        path.close()
        fill.color = mix(if (night) 0.08f else 0.12f)
        for (i in 0 until 16) {
            canvas.drawPath(path, fill)
            canvas.rotate(22.5f)
        }
        canvas.restore()
        // Rings of dots that breathe outward.
        for (ring in 0 until 4) {
            val r = (172 + ring * 26 + sin(time * 1.1 - ring * 0.7).toFloat() * 5) * u
            fill.color = fade(ink, 0.5f - ring * 0.1f)
            for (i in 0 until 36) {
                val a = i * PI / 18 + ring * PI / 36 - time * 0.03
                canvas.drawCircle(
                    cos(a).toFloat() * r, sin(a).toFloat() * r, (3.4f - ring * 0.6f) * u, fill,
                )
            }
        }
        canvas.restore()
    }

    private companion object {
        /** A number from 0 to 1 that is always the same for [i] and [k]. */
        fun hash(i: Int, k: Int): Double {
            val v = sin(i * 12.9898 + k * 78.233) * 43758.5453
            return v - floor(v)
        }

        fun degrees(radians: Float) = radians * 180f / PI.toFloat()

        fun fade(color: Int, alpha: Float) =
            (color and 0xFFFFFF) or ((alpha.coerceIn(0f, 1f) * 255 + 0.5f).toInt() shl 24)

        fun lerp(a: Int, b: Int, t: Float): Int {
            var out = 0
            for (shift in intArrayOf(24, 16, 8, 0)) {
                val from = a ushr shift and 0xFF
                val to = b ushr shift and 0xFF
                out = out or ((from + (to - from) * t + 0.5f).toInt() shl shift)
            }
            return out
        }

        fun luminance(color: Int): Double {
            fun channel(shift: Int): Double {
                val c = (color ushr shift and 0xFF) / 255.0
                return if (c <= 0.03928) c / 12.92 else ((c + 0.055) / 1.055).pow(2.4)
            }
            return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
        }
    }
}
