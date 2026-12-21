package com.eyeguardian.app

import java.time.ZonedDateTime
import org.junit.Assert.*
import org.junit.Test

class ComfortTest {
    private val face = Pose(0f, 0f, 0f, 1f)

    @Test fun stalledCameraLosesActiveStatusAndRetriesWithBackoff() {
        val health = CameraHealth()
        health.begin(0)
        assertEquals(ProtectionState.STARTING, health.state(100))
        health.received(500)
        assertEquals(ProtectionState.ACTIVE, health.state(2000))
        assertEquals(ProtectionState.RETRYING, health.state(4500))
        assertFalse(health.retryDue(6499))
        assertTrue(health.retryDue(6500))
        assertTrue(health.retryDue(12500))
        assertFalse(health.retryDue(18500))
        assertTrue(health.retryDue(24500))
        health.received(25000)
        assertEquals(ProtectionState.ACTIVE, health.state(25000))
        assertTrue(health.retryDue(31000))
    }

    @Test fun unlockRequiresNewReadingsEvenIfBindSucceeds() {
        val health = CameraHealth()
        health.received(100)
        health.begin(200)
        assertEquals(ProtectionState.STARTING, health.state(201))
        assertTrue(health.retryDue(6200))
        assertEquals(ProtectionState.RETRYING, health.state(6200))
        health.received(6300)
        assertEquals(ProtectionState.ACTIVE, health.state(6300))
    }

    @Test fun standardPacingDoesNotChangeWhenFaceIsMissing() {
        val pacing = AnalysisPacing()
        pacing.record(0, DistanceStatus.UNKNOWN)
        assertEquals(55L, pacing.delayMs(5000, false, true, true))
        assertEquals(200L, pacing.delayMs(5000, false, false, false))
    }

    @Test fun betaRecoversOnFirstFaceAndKeepsBlinkAndTiltCadence() {
        val pacing = AnalysisPacing()
        pacing.record(0, DistanceStatus.UNKNOWN)
        assertEquals(55L, pacing.delayMs(999, true, true, true))
        assertEquals(400L, pacing.delayMs(1000, true, true, true))
        pacing.record(1200, DistanceStatus.COMFORTABLE)
        assertEquals(55L, pacing.delayMs(1200, true, true, true))
        assertEquals(55L, pacing.delayMs(4000, true, true, false))
        assertEquals(200L, pacing.delayMs(4000, true, false, true))
        assertEquals(400L, pacing.delayMs(4000, true, false, false))
        pacing.record(4400, DistanceStatus.GETTING_CLOSE)
        assertEquals(200L, pacing.delayMs(4400, true, false, false))
    }

    @Test fun previewRateIgnoresTimeWhilePaused() {
        val stats = PreviewStats()
        for (t in 0L until 3000L step 200) assertNull(stats.sample(t))
        assertEquals("5.0 checks/sec", stats.sample(3000))
        assertNull(stats.sample(9000))
        for (t in 9400L until 12200L step 400) assertNull(stats.sample(t))
        assertEquals("2.5 checks/sec", stats.sample(12200))
    }

    @Test fun nightSpansMidnightAndStopsAtWakeTime() {
        val now = ZonedDateTime.parse("2026-11-06T01:00:00+05:30")
        assertEquals(now.minusHours(3), nightStart(now, 1320, 420))
        assertNull(nightStart(now.plusHours(6), 1320, 420))
        assertNull(nightStart(now, 60, 60))
    }

    @Test fun blinkRequiresReopeningAndLowRateNeedsTwoMinutes() {
        val tracker = ComfortTracker()
        for (t in 0L..120000L step 100) {
            val sample = if (t == 1000L) face.copy(eyes = 0f) else face
            val tip = tracker.sample(t, sample, true, false, false)
            if (t == 60000L) assertEquals(1, tracker.rate)
            if (t < 120000L) assertNull(tip) else assertNotNull(tip)
        }
    }

    @Test fun missingFaceDoesNotCountAsLowBlinkRate() {
        val tracker = ComfortTracker()
        for (t in 0L..150000L step 100) {
            assertNull(tracker.sample(t, if (t % 10000L == 0L) null else face, true, false, false))
        }
        assertNull(tracker.rate)
    }

    @Test fun timerRepeatsAtSelectedInterval() {
        val tracker = ComfortTracker()
        for (t in 0L..30000L step 100) {
            assertEquals(t == 15000L || t == 30000L, tracker.sample(t, face, true, false, false, 15000L) != null)
        }
    }

    @Test fun tiltSurvivesMissedFrameAndLightCooldown() {
        val tracker = ComfortTracker()
        for (t in 0L..30100L step 100) {
            val sample = when {
                t <= 20000 -> face
                t == 25000L -> null
                else -> face.copy(roll = 20f)
            }
            assertEquals(t == 20000L || t == 30100L, tracker.sample(t, sample, false, true, true) != null)
        }
    }

    @Test fun sustainedSignalsAndCooldown() {
        for (light in listOf(false, true)) {
            val tracker = ComfortTracker()
            val threshold = if (light) 20000L else 10000L
            for (t in 0L..60000L step 500) {
                val tip = tracker.sample(t, face.copy(pitch = -30f), false, !light, light)
                assertEquals(t == threshold, tip != null)
            }
        }
    }
}
