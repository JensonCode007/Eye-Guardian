package com.eyeguardian.app

import org.junit.Assert.*
import org.junit.Test

class ViewerFocusTest {
    private val viewer = FaceBox(.5f, .5f, .4f)

    @Test fun favorsLargeCenteredFaceRegardlessOfOrder() {
        val focus = ViewerFocus()
        assertEquals(1, focus.pick(listOf(FaceBox(.8f, .5f, .2f), viewer), 0))
        assertEquals(0, focus.pick(listOf(viewer, FaceBox(.55f, .5f, .2f)), 100))
        assertEquals(1, focus.pick(listOf(FaceBox(.1f, .5f, .45f), viewer), 2000))
    }

    @Test fun retainsViewerThroughSmallPositionAndSizeChangesThenExpires() {
        val focus = ViewerFocus()
        val nearby = FaceBox(.71f, .5f, .55f)
        focus.pick(listOf(viewer), 0)
        val boxes = listOf(nearby, viewer.copy(x = .48f))
        assertEquals(1, focus.pick(boxes, 200))
        assertEquals(0, focus.pick(boxes, 1500))
    }

    @Test fun publicModeCancelsAndBriefAppearancesAreSilent() {
        val alert = ExtraFaceAlert()
        repeat(20) { assertFalse(alert.sample(false, true, it * 200L)) }
        assertFalse(alert.sample(true, true, 4000))
        assertFalse(alert.sample(true, false, 4200))
        assertFalse(alert.sample(true, true, 6200))
        for (t in 6400L..8200L step 200) alert.sample(true, true, t)
        assertTrue(alert.showing)
        assertFalse(alert.sample(false, true, 8300))
    }

    @Test fun ignoreLastsUntilAbsenceAndNoRemindsAfterThirtySeconds() {
        val alert = ExtraFaceAlert()
        for (t in 0L..2000L step 200) assertEquals(t == 2000L, alert.sample(true, true, t))
        alert.answer(false, 2000)
        for (t in 2200L..32000L step 200) assertEquals(t == 32000L, alert.sample(true, true, t))
        alert.answer(true, 32000)
        for (t in 32200L..64000L step 200) assertFalse(alert.sample(true, true, t))
        assertFalse(alert.sample(true, false, 67000))
        for (t in 68000L..70000L step 200) assertEquals(t == 70000L, alert.sample(true, true, t))
    }
}
