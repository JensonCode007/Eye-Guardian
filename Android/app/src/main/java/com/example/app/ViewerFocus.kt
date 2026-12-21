package com.eyeguardian.app

import kotlin.math.abs

// Normalized coordinates in the rotation-corrected detector image. No face identifiers.
internal data class FaceBox(val x: Float, val y: Float, val width: Float)

internal class ViewerFocus {
    private var previous: FaceBox? = null
    private var lastSeen = -1L

    fun pick(boxes: List<FaceBox>, now: Long): Int {
        val recent = previous?.takeIf { now - lastSeen in 0L..1000L }
        val best = boxes.indices.maxByOrNull { i ->
            val box = boxes[i]
            val centering = abs(box.x - .5f) + .5f * abs(box.y - .5f)
            val continuity = if (recent == null) 0f else {
                val motion = abs(box.x - recent.x) + abs(box.y - recent.y)
                (.18f - motion - abs(box.width - recent.width)).coerceAtLeast(0f)
            }
            box.width * (1f - .85f * centering.coerceAtMost(1f)) + continuity
        } ?: return -1
        previous = boxes[best]
        lastSeen = now
        return best
    }
}

internal const val PRIVATE_VIEW = "private_view"

internal class ExtraFaceAlert {
    private var firstSeen = -1L
    private var lastSeen = -1L
    private var ignored = false
    private var remindAt = 0L
    var showing = false
        private set

    fun reset() {
        firstSeen = -1
        lastSeen = -1
        ignored = false
        remindAt = 0
        showing = false
    }

    fun sample(privateMode: Boolean, extraFace: Boolean, now: Long): Boolean {
        if (!privateMode) {
            reset()
            return false
        }
        if (lastSeen >= 0 && now - lastSeen >= 3000) reset()
        if (extraFace) {
            if (firstSeen < 0 || now - lastSeen > 750) firstSeen = now
            lastSeen = now
            if (!ignored && now - firstSeen >= 2000 && now >= remindAt) showing = true
        } else {
            firstSeen = -1
        }
        return showing
    }

    fun answer(ignore: Boolean, now: Long) {
        if (!showing) return
        showing = false
        ignored = ignore
        remindAt = now + 30000
    }
}
