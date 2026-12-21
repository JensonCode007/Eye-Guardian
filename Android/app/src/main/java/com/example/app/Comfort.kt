package com.eyeguardian.app

import java.time.ZonedDateTime
import kotlin.math.abs

internal fun nightStart(now: ZonedDateTime, start: Int, end: Int): ZonedDateTime? {
    val minute = now.hour * 60 + now.minute
    if (start == end || (if (start < end) minute !in start until end else minute in end until start)) return null
    val day = if (minute < start) now.toLocalDate().minusDays(1) else now.toLocalDate()
    return day.atStartOfDay().plusMinutes(start.toLong()).atZone(now.zone)
}

internal data class Pose(val roll: Float, val pitch: Float, val yaw: Float, val eyes: Float?)

internal enum class ProtectionState(val title: String, val detail: String) {
    OFF("Ready when you are", "Start background protection in Distance Lab."),
    PAUSED("Protection paused", "Camera checks resume when you unlock your phone."),
    STARTING("Starting camera", "Waiting for camera readings."),
    ACTIVE("Background protection is active", "Camera readings are arriving. Distance checks need a clear face in good light."),
    RETRYING("Camera interrupted", "Trying to reconnect automatically. If this continues, close other camera apps and retry in Distance Lab.")
}

// Main-thread only. A successful bind alone cannot establish that frames are flowing.
internal class CameraHealth {
    private var lastGood = -1L
    private var nextRetry = 0L
    private var failures = 0

    fun begin(now: Long) {
        lastGood = -1L
        failures = 0
        nextRetry = now + 6000
    }

    fun received(now: Long) {
        lastGood = now
        failures = 0
        nextRetry = now + 6000
    }

    fun state(now: Long): ProtectionState = when {
        lastGood >= 0 && now - lastGood < 4000 -> ProtectionState.ACTIVE
        failures > 0 || lastGood >= 0 || now >= nextRetry -> ProtectionState.RETRYING
        else -> ProtectionState.STARTING
    }

    fun retryDue(now: Long): Boolean {
        if (now < nextRetry) return false
        failures = (failures + 1).coerceAtMost(3)
        nextRetry = now + when (failures) {
            1 -> 6000L
            2 -> 12000L
            else -> 30000L
        }
        return true
    }
}

/** The analyzer calls this once per completed sample, before releasing the camera frame. */
internal class AnalysisPacing {
    @Volatile private var missingSince = -1L
    @Volatile private var comfortableSince = -1L

    fun record(now: Long, status: DistanceStatus) {
        if (status != DistanceStatus.UNKNOWN && status != DistanceStatus.LOW_LIGHT) {
            missingSince = -1L
        } else if (missingSince < 0) missingSince = now

        if (status != DistanceStatus.COMFORTABLE) {
            comfortableSince = -1L
        } else if (comfortableSince < 0) comfortableSince = now
    }

    fun delayMs(now: Long, optimized: Boolean, blink: Boolean, tilt: Boolean): Long {
        if (optimized && missingSince >= 0 && now - missingSince >= 1000) return 400L
        if (blink) return 55L
        if (optimized && !tilt && comfortableSince >= 0 && now - comfortableSince >= 2000) return 400L
        return 200L
    }
}

internal class PreviewStats {
    var nextPaint = 0L
    private var start = -1L
    private var previous = -1L
    private var samples = 0

    fun sample(now: Long): String? {
        if (previous < 0 || now - previous > 1500L) {
            start = now
            samples = 0
        }
        previous = now
        val elapsed = now - start
        if (elapsed == 0L) return null
        samples++
        if (elapsed < 3000L) return null
        val tenths = (samples * 10000L + elapsed / 2) / elapsed
        start = now
        samples = 0
        return "${tenths / 10}.${tenths % 10} checks/sec"
    }
}

internal class ComfortTracker {
    private var previous = -1L
    private var open = false
    private var closed = -1L
    private var observed = 0L
    private var count = 0
    private var lowMinutes = 0
    private var tilted = 0L
    private var mismatch = 0L
    private var nextLight = 0L
    private var nextTilt = 0L
    private var lastTilt = -1L
    private var blinkTime = 0L
    private var interval = 0L
    val tiltSeconds get() = (tilted / 1000).coerceAtMost(10)
    val remaining get() = (interval - blinkTime + 999) / 1000
    val detected get() = count
    var rate: Int? = null
        private set

    private fun resetEyes() {
        open = false
        closed = -1
        observed = 0
        count = 0
        lowMinutes = 0
        rate = null
    }

    fun sample(now: Long, pose: Pose?, blink: Boolean, posture: Boolean, brightInDark: Boolean, timerMillis: Long = 0): String? {
        val elapsed = now - previous
        val gap = previous < 0 || elapsed !in 0..1000
        previous = now
        if (gap) {
            resetEyes()
            tilted = 0
            mismatch = 0
        }
        val dt = if (gap) 0L else elapsed
        mismatch = if (brightInDark) mismatch + dt else 0
        if (!posture || gap || now - lastTilt > 1500) tilted = 0
        if (posture && pose != null && (abs(pose.roll) >= 16 || pose.pitch <= -18)) {
            tilted += dt
            lastTilt = now
        }
        if (!blink || gap || timerMillis != interval) blinkTime = 0
        interval = timerMillis
        if (blink && pose != null) blinkTime += dt
        val eye = pose?.eyes
        var low = false
        if (!blink || pose == null || abs(pose.yaw) > 18 || eye == null || eye !in 0f..1f) {
            resetEyes()
        } else {
            observed += dt
            if (eye >= .7f) {
                if (closed >= 0 && now - closed in 40..500) count++
                open = true
                closed = -1
            } else if (eye <= .3f && open) {
                closed = now
                open = false
            }
            if (observed >= 60_000) {
                rate = count
                lowMinutes = if (count < 8) lowMinutes + 1 else 0
                low = lowMinutes >= 2
                observed = 0
                count = 0
            }
        }
        if (tilted >= 10_000 && now >= nextTilt && now == lastTilt) {
            nextTilt = now + 120_000
            return "Head tilted relative to your phone. Try adjusting your position."
        }
        if (blink && timerMillis > 0 && blinkTime >= timerMillis && pose != null) {
            blinkTime = 0
            return "Blink break · relax your eyes and blink gently."
        }
        if (low && timerMillis == 0L) return "Few blinks detected. Pause and blink gently."
        if (mismatch >= 20_000 && now >= nextLight) {
            nextLight = now + 600_000
            return "Bright screen in a dim scene. Try lowering brightness or adding a soft light."
        }
        return null
    }
}
