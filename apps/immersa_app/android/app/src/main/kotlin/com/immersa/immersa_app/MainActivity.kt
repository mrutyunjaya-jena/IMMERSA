package com.immersa.immersa_app

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.Virtualizer
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.ln
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.immersa.audio/dsp"

    private var mediaPlayer: MediaPlayer? = null
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null

    private var currentGains: DoubleArray = DoubleArray(10) { 0.0 }
    private var isKaraokeActive: Boolean = false
    private var isVocalOnlyActive: Boolean = false
    private var bassBoostEnabled: Boolean = false
    private var bassBoostStrength: Double = 0.0
    private var virtualizerEnabled: Boolean = false
    private var virtualizerStrength: Double = 0.0

    private var masterVolume: Float = 1.0f

    // 8D Native Orbit Engine
    private var is8dActive: Boolean = false
    private var orbitSpeedHz: Double = 0.12
    private var orbitRadiusM: Double = 2.2
    private var orbitClockwise: Boolean = true
    private var orbitPhase: Double = 0.0
    private val mainHandler = Handler(Looper.getMainLooper())
    private var orbitRunnable: Runnable? = null

    private val targetFreqs = doubleArrayOf(31.25, 62.5, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0, 16000.0)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "init" -> {
                        result.success(true)
                    }

                    // --- Playback Controls ---
                    "playFile" -> {
                        val path = call.argument<String>("path") ?: ""
                        val success = startPlayback(path)
                        result.success(success)
                    }
                    "resume" -> {
                        try {
                            mediaPlayer?.start()
                            start8dEngine()
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "pause" -> {
                        try {
                            mediaPlayer?.pause()
                            stop8dEngine()
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "stop" -> {
                        try {
                            mediaPlayer?.stop()
                            stop8dEngine()
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "seek" -> {
                        val positionMs = call.argument<Int>("positionMs") ?: 0
                        try {
                            mediaPlayer?.seekTo(positionMs)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "setVolume" -> {
                        val vol = (call.argument<Double>("volume") ?: 1.0).toFloat().coerceIn(0f, 1f)
                        masterVolume = vol
                        if (!is8dActive) {
                            mediaPlayer?.setVolume(vol, vol)
                        }
                        result.success(true)
                    }
                    "getPosition" -> {
                        val pos = try { mediaPlayer?.currentPosition ?: 0 } catch (_: Exception) { 0 }
                        result.success(pos)
                    }
                    "getDuration" -> {
                        val dur = try { mediaPlayer?.duration ?: 0 } catch (_: Exception) { 0 }
                        result.success(dur)
                    }
                    "isPlaying" -> {
                        val playing = try { mediaPlayer?.isPlaying ?: false } catch (_: Exception) { false }
                        result.success(playing)
                    }

                    // --- DSP & AudioFX Controls ---
                    "setEqBand" -> {
                        val band = call.argument<Int>("band") ?: 0
                        val gainDb = call.argument<Double>("gainDb") ?: 0.0
                        if (band in currentGains.indices) {
                            currentGains[band] = gainDb
                            isKaraokeActive = false
                            isVocalOnlyActive = false
                            applyGainsToEqualizer()
                        }
                        result.success(true)
                    }
                    "setEqGains" -> {
                        val gains = call.argument<List<Double>>("gains") ?: listOf()
                        for (i in gains.indices) {
                            if (i < currentGains.size) {
                                currentGains[i] = gains[i]
                            }
                        }
                        isKaraokeActive = false
                        isVocalOnlyActive = false
                        applyGainsToEqualizer()
                        result.success(true)
                    }
                    "setBassBoost" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val strength = call.argument<Double>("strength") ?: 0.5
                        bassBoostEnabled = enabled
                        bassBoostStrength = strength
                        applyBassBoost()
                        result.success(true)
                    }
                    "setVirtualizer" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val strength = call.argument<Double>("strength") ?: 0.5
                        virtualizerEnabled = enabled
                        virtualizerStrength = strength
                        applyVirtualizer()
                        result.success(true)
                    }
                    "setKaraoke" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        isKaraokeActive = enabled
                        isVocalOnlyActive = false
                        applyKaraokeFilter()
                        result.success(true)
                    }
                    "setVocalOnly" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        isVocalOnlyActive = enabled
                        isKaraokeActive = false
                        applyVocalOnlyFilter()
                        result.success(true)
                    }
                    "setStemGains" -> {
                        val vocal = call.argument<Double>("vocal") ?: 1.0
                        val bass = call.argument<Double>("bass") ?: 1.0
                        val drums = call.argument<Double>("drums") ?: 1.0
                        val inst = call.argument<Double>("inst") ?: 1.0
                        applyStemMix(vocal, bass, drums, inst)
                        result.success(true)
                    }
                    "set8dParams" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val speed = call.argument<Double>("speed") ?: 0.12
                        val radius = call.argument<Double>("radius") ?: 2.2
                        val clockwise = call.argument<Boolean>("clockwise") ?: true
                        is8dActive = enabled
                        orbitSpeedHz = speed
                        orbitRadiusM = radius
                        orbitClockwise = clockwise

                        if (enabled && (mediaPlayer?.isPlaying == true)) {
                            start8dEngine()
                        } else {
                            stop8dEngine()
                            mediaPlayer?.setVolume(masterVolume, masterVolume)
                        }
                        result.success(true)
                    }
                    "resetEq" -> {
                        isKaraokeActive = false
                        isVocalOnlyActive = false
                        currentGains.fill(0.0)
                        applyGainsToEqualizer()
                        bassBoostEnabled = false
                        bassBoost?.enabled = false
                        virtualizerEnabled = false
                        virtualizer?.enabled = false
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                e.printStackTrace()
                result.error("AUDIOFX_ERROR", e.message, null)
            }
        }
    }

    private fun startPlayback(path: String): Boolean {
        return try {
            stop8dEngine()
            releaseEffects()
            mediaPlayer?.release()
            mediaPlayer = null

            val file = File(path)
            if (!file.exists()) {
                return false
            }

            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(file.absolutePath)
                prepare()
            }

            mediaPlayer = player
            attachAudioEffects(player.audioSessionId)
            player.setVolume(masterVolume, masterVolume)
            player.start()

            if (is8dActive) {
                start8dEngine()
            }

            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun attachAudioEffects(audioSessionId: Int) {
        try {
            releaseEffects()

            // Attach Equalizer directly to MediaPlayer audio session
            equalizer = Equalizer(10000, audioSessionId).apply {
                enabled = true
            }

            // Attach BassBoost directly to MediaPlayer audio session
            bassBoost = BassBoost(10000, audioSessionId).apply {
                enabled = bassBoostEnabled
            }

            // Attach Virtualizer directly to MediaPlayer audio session
            virtualizer = Virtualizer(10000, audioSessionId).apply {
                enabled = virtualizerEnabled
            }

            if (isKaraokeActive) {
                applyKaraokeFilter()
            } else if (isVocalOnlyActive) {
                applyVocalOnlyFilter()
            } else {
                applyGainsToEqualizer()
            }

            applyBassBoost()
            applyVirtualizer()
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun applyGainsToEqualizer() {
        val eq = equalizer ?: return
        try {
            val numBands = eq.numberOfBands.toInt()
            val minEq = eq.bandLevelRange[0].toInt()
            val maxEq = eq.bandLevelRange[1].toInt()

            for (i in 0 until numBands) {
                val centerHz = (eq.getCenterFreq(i.toShort()) / 1000.0).coerceAtLeast(20.0)
                val interpolatedGainDb = interpolateGain(centerHz, currentGains)
                val targetMilliBels = (interpolatedGainDb * 100.0).toInt().coerceIn(minEq, maxEq)
                eq.setBandLevel(i.toShort(), targetMilliBels.toShort())
            }
            eq.enabled = true
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun interpolateGain(freqHz: Double, gains: DoubleArray): Double {
        if (gains.isEmpty()) return 0.0
        val logFreq = ln(freqHz)
        var closestIdx = 0
        var minDiff = Double.MAX_VALUE

        for (j in targetFreqs.indices) {
            val diff = abs(logFreq - ln(targetFreqs[j]))
            if (diff < minDiff) {
                minDiff = diff
                closestIdx = j
            }
        }

        return if (closestIdx < gains.size) gains[closestIdx] else gains.last()
    }

    private fun applyBassBoost() {
        val bb = bassBoost ?: return
        try {
            bb.enabled = bassBoostEnabled
            if (bassBoostEnabled) {
                val targetStrength = (bassBoostStrength * 1000.0).toInt().coerceIn(0, 1000)
                bb.setStrength(targetStrength.toShort())
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun applyVirtualizer() {
        val v = virtualizer ?: return
        try {
            v.enabled = virtualizerEnabled
            if (virtualizerEnabled) {
                val targetStrength = (virtualizerStrength * 1000.0).toInt().coerceIn(0, 1000)
                v.setStrength(targetStrength.toShort())
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun applyKaraokeFilter() {
        val eq = equalizer ?: return
        try {
            val numBands = eq.numberOfBands.toInt()
            val minEq = eq.bandLevelRange[0].toInt()
            val maxEq = eq.bandLevelRange[1].toInt()

            if (isKaraokeActive) {
                for (i in 0 until numBands) {
                    val centerHz = eq.getCenterFreq(i.toShort()) / 1000.0
                    val gainDb = when {
                        centerHz < 250.0 -> +7.0 // Sub bass boost
                        centerHz in 300.0..3500.0 -> -15.0 // Steep vocal notch cut
                        else -> +6.0 // Air treble
                    }
                    val level = (gainDb * 100.0).toInt().coerceIn(minEq, maxEq)
                    eq.setBandLevel(i.toShort(), level.toShort())
                }
                bassBoost?.enabled = true
                bassBoost?.setStrength(800.toShort())
                virtualizer?.enabled = true
                virtualizer?.setStrength(850.toShort())
                eq.enabled = true
            } else {
                applyGainsToEqualizer()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun applyVocalOnlyFilter() {
        val eq = equalizer ?: return
        try {
            val numBands = eq.numberOfBands.toInt()
            val minEq = eq.bandLevelRange[0].toInt()
            val maxEq = eq.bandLevelRange[1].toInt()

            if (isVocalOnlyActive) {
                for (i in 0 until numBands) {
                    val centerHz = eq.getCenterFreq(i.toShort()) / 1000.0
                    val gainDb = when {
                        centerHz in 400.0..4000.0 -> +14.0 // Vocal speech presence boost
                        centerHz < 250.0 -> -15.0 // Low bass cut
                        else -> -12.0 // Cymbal splash cut
                    }
                    val level = (gainDb * 100.0).toInt().coerceIn(minEq, maxEq)
                    eq.setBandLevel(i.toShort(), level.toShort())
                }
                bassBoost?.enabled = false
                virtualizer?.enabled = false
                eq.enabled = true
            } else {
                applyGainsToEqualizer()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun applyStemMix(vocal: Double, bass: Double, drums: Double, inst: Double) {
        val eq = equalizer ?: return
        try {
            val numBands = eq.numberOfBands.toInt()
            val minEq = eq.bandLevelRange[0].toInt()
            val maxEq = eq.bandLevelRange[1].toInt()

            for (i in 0 until numBands) {
                val centerHz = eq.getCenterFreq(i.toShort()) / 1000.0
                val gainFactor = when {
                    centerHz < 150.0 -> bass
                    centerHz in 150.0..500.0 -> (bass + drums) * 0.5
                    centerHz in 500.0..3000.0 -> vocal
                    centerHz in 3000.0..8000.0 -> (drums + inst) * 0.5
                    else -> inst
                }
                val gainDb = ((gainFactor - 1.0) * 14.0).coerceIn(-15.0, 15.0)
                val level = (gainDb * 100.0).toInt().coerceIn(minEq, maxEq)
                eq.setBandLevel(i.toShort(), level.toShort())
            }

            if (bass > 1.0) {
                bassBoost?.enabled = true
                bassBoost?.setStrength((((bass - 1.0) * 2.0).coerceIn(0.0, 1.0) * 1000).toInt().toShort())
            } else if (bass < 0.5) {
                bassBoost?.enabled = false
            }

            if (inst > 1.0) {
                virtualizer?.enabled = true
                virtualizer?.setStrength((((inst - 1.0) * 2.0).coerceIn(0.0, 1.0) * 1000).toInt().toShort())
            }

            eq.enabled = true
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun start8dEngine() {
        stop8dEngine()
        if (!is8dActive) return

        orbitRunnable = object : Runnable {
            override fun run() {
                val player = mediaPlayer
                if (player != null && player.isPlaying && is8dActive) {
                    val step = orbitSpeedHz * (if (orbitClockwise) 0.12 else -0.12)
                    orbitPhase += step

                    val pan = (sin(orbitPhase) * (orbitRadiusM / 2.5)).coerceIn(-1.0, 1.0).toFloat()
                    val distGain = (0.78 + 0.22 * cos(orbitPhase)).coerceIn(0.45, 1.0).toFloat()

                    val leftVol = (masterVolume * distGain * (1f - pan).coerceIn(0f, 1f)).coerceIn(0f, 1f)
                    val rightVol = (masterVolume * distGain * (1f + pan).coerceIn(0f, 1f)).coerceIn(0f, 1f)

                    try {
                        player.setVolume(leftVol, rightVol)
                    } catch (_: Exception) {}

                    val virtStrength = ((0.5 + 0.5 * cos(orbitPhase)) * 1000.0).toInt().coerceIn(0, 1000).toShort()
                    try {
                        virtualizer?.enabled = true
                        virtualizer?.setStrength(virtStrength)
                    } catch (_: Exception) {}

                    mainHandler.postDelayed(this, 25) // 40 FPS smooth native orbit
                }
            }
        }
        mainHandler.post(orbitRunnable!!)
    }

    private fun stop8dEngine() {
        orbitRunnable?.let { mainHandler.removeCallbacks(it) }
        orbitRunnable = null
    }

    private fun releaseEffects() {
        try {
            equalizer?.release()
            equalizer = null
            bassBoost?.release()
            bassBoost = null
            virtualizer?.release()
            virtualizer = null
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    override fun onDestroy() {
        stop8dEngine()
        releaseEffects()
        mediaPlayer?.release()
        mediaPlayer = null
        super.onDestroy()
    }
}
