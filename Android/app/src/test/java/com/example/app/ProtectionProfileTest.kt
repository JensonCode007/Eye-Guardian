package com.eyeguardian.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ProtectionProfileTest {
    @Test
    fun savedPositionAndSmallMovementsStayComfortable() {
        for (ratio in listOf(.25f, .4f, .6f)) {
            val profile = CustomDistanceProfile("desk", "Desk", 45, ratio, 5000L, 60000L).asDistanceProfile()
            fun status(scale: Float) = DistanceResult.fromFaceWidthRatio(ratio * scale, profile).status
            assertEquals(DistanceStatus.COMFORTABLE, status(.9f))
            assertEquals(DistanceStatus.COMFORTABLE, status(1f))
            assertEquals(DistanceStatus.COMFORTABLE, status(1.05f))
            assertEquals(DistanceStatus.GETTING_CLOSE, status(1.09f))
            assertEquals(DistanceStatus.TOO_CLOSE, status(1.13f))
        }
        assertEquals(DistanceStatus.TOO_CLOSE, DistanceResult.fromFaceWidthRatio(.4f).status)
    }

    @Test
    fun calibrationWaitsForStableReadingsAndUsesMedian() {
        val window = DistanceCalibration()
        listOf(.5f, .39f, .4f, .41f, .4f).forEachIndexed { i, value -> window.add(value, i * 200L) }
        assertEquals(null, window.position(800))
        window.add(.405f, 1000L)
        assertEquals(.4f, window.position(1000))
        assertEquals(null, window.position(1800))
    }

    @Test
    fun missingFaceInvalidatesCalibration() {
        val window = DistanceCalibration()
        repeat(5) { window.add(.45f, it * 100L) }
        window.add(null, 500L)
        window.add(.45f, 600L)
        assertEquals(null, window.position(600))
    }

    @Test
    fun modesHaveDifferentSensitivityAndReminderRules() {
        assertTrue(ProtectionMode.STUDY.tooCloseRatio < ProtectionMode.WORK.tooCloseRatio)
        assertTrue(ProtectionMode.GAMING.warningDelayMillis > ProtectionMode.READING.warningDelayMillis)
        assertTrue(ProtectionMode.GAMING.warningCooldownMillis > ProtectionMode.STUDY.warningCooldownMillis)
    }

    @Test
    fun ambientLightBucketsUseOnDeviceLumaOnly() {
        assertEquals(AmbientLightLevel.DIM, ambientLightLevelFromLuma(10f))
        assertEquals(AmbientLightLevel.COMFORTABLE, ambientLightLevelFromLuma(120f))
        assertEquals(AmbientLightLevel.BRIGHT, ambientLightLevelFromLuma(240f))
    }

    @Test
    fun distanceWarningGatePreventsImmediateRepeatedAlerts() {
        val profile = ProtectionMode.READING.asDistanceProfile()
        assertTrue(
            shouldIssueDistanceWarning(
                DistanceStatus.TOO_CLOSE,
                nowMillis = 6_000L,
                tooCloseSinceMillis = 0L,
                lastWarningMillis = 0L,
                warningSentForBlock = false,
                profile = profile
            ).not()
        )
        assertTrue(
            shouldIssueDistanceWarning(
                DistanceStatus.TOO_CLOSE,
                nowMillis = 6_000L,
                tooCloseSinceMillis = 1_000L,
                lastWarningMillis = 0L,
                warningSentForBlock = false,
                profile = profile
            )
        )
        assertFalse(
            shouldIssueDistanceWarning(
                DistanceStatus.TOO_CLOSE,
                nowMillis = 7_000L,
                tooCloseSinceMillis = 1_000L,
                lastWarningMillis = 6_000L,
                warningSentForBlock = false,
                profile = profile
            )
        )
    }

    @Test
    fun distanceWarningCooldownAllowsCalmRepeatAfterTheInterval() {
        val profile = ProtectionMode.READING.asDistanceProfile()
        assertTrue(
            shouldIssueDistanceWarning(
                DistanceStatus.TOO_CLOSE,
                nowMillis = 100_000L,
                tooCloseSinceMillis = 1_000L,
                lastWarningMillis = 1_000L,
                warningSentForBlock = true,
                profile = profile
            )
        )
    }
}
