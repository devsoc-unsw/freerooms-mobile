package com.devsoc.freerooms.feature.map.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class WalkingRouteTest {

    @Test
    fun decodesGoogleExamplePolyline() {
        val points = decodePolyline("_p~iF~ps|U_ulLnnqC_mqNvxq`@")
        val expected = listOf(38.5 to -120.2, 40.7 to -120.95, 43.252 to -126.453)
        assertEquals(expected.size, points.size)
        points.zip(expected).forEach { (point, exp) ->
            assertEquals(exp.first, point.latitude, 1e-6)
            assertEquals(exp.second, point.longitude, 1e-6)
        }
    }

    @Test
    fun decodesEmptyAndTruncatedInputWithoutCrashing() {
        assertTrue(decodePolyline("").isEmpty())
        assertEquals(1, decodePolyline("_p~iF~ps|U_ulL").size)
    }

    @Test
    fun formatsSummaryLikeIos() {
        assertEquals("5 Mins (430m)", formatWalkingSummary(durationSeconds = 290, distanceMeters = 430))
        assertEquals("1 Min (40m)", formatWalkingSummary(durationSeconds = 20, distanceMeters = 40))
        assertEquals("1 Min (0m)", formatWalkingSummary(durationSeconds = 0, distanceMeters = 0))
        assertEquals("18 Mins (1.4km)", formatWalkingSummary(durationSeconds = 1021, distanceMeters = 1420))
        assertEquals("1.0km", formatDistance(1000))
    }
}
