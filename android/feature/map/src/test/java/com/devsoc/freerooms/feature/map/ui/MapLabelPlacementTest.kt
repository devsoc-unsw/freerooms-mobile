package com.devsoc.freerooms.feature.map.ui

import com.devsoc.freerooms.feature.buildings.data.Building
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class MapLabelPlacementTest {

    private fun candidate(id: String, x: Float, y: Float, width: Float = 60f) =
        LabelCandidate(id = id, x = x, y = y, dotRadius = 8f, labelWidth = width, labelHeight = 14f)

    @Test
    fun farApartLabelsAreAllShown() {
        val result = placeLabels(
            listOf(candidate("a", 0f, 0f), candidate("b", 200f, 0f), candidate("c", 0f, 200f)),
        )
        assertEquals(setOf("a", "b", "c"), result)
    }

    @Test
    fun overlappingLowerPriorityLabelIsHidden() {
        // b's label overlaps a's label horizontally (same row, 30dp apart, 60dp wide labels).
        val result = placeLabels(listOf(candidate("a", 0f, 0f), candidate("b", 30f, 0f)))
        assertEquals(setOf("a"), result)
    }

    @Test
    fun forcedLabelWinsOverHigherPriority() {
        val result = placeLabels(
            listOf(candidate("a", 0f, 0f), candidate("b", 30f, 0f)),
            forcedIds = setOf("b"),
        )
        assertEquals(setOf("b"), result)
    }

    @Test
    fun labelOverlappingAnotherDotIsHidden() {
        // b's dot sits directly under a's dot, inside where a's label would go.
        val result = placeLabels(listOf(candidate("a", 0f, 0f), candidate("b", 0f, 18f, width = 4f)))
        assertTrue("a" !in result)
    }

    @Test
    fun zoomingInRevealsMoreLabels() {
        val buildings = listOf(
            Building(id = "K-A", name = "A", lat = -33.9170, long = 151.2310, numberOfAvailableRooms = 10),
            Building(id = "K-B", name = "B", lat = -33.9171, long = 151.2312, numberOfAvailableRooms = 5),
            Building(id = "K-C", name = "C", lat = -33.9173, long = 151.2311, numberOfAvailableRooms = 1),
        )
        fun visibleAt(zoom: Float): Set<String> {
            val ordered = buildings.sortedWith(MapLabelPriority.comparator)
            val origin = ordered.first()
            val candidates = ordered.map {
                val p = MapLabelProjection.toScreenDp(it.lat, it.long, origin.lat, origin.long, zoom)
                LabelCandidate(it.id, p.x, p.y, 8.5f, 60f, 14f)
            }
            return placeLabels(candidates)
        }
        val far = visibleAt(15f)
        val near = visibleAt(19f)
        assertTrue(far.isNotEmpty())
        assertTrue(far.size < near.size)
        assertEquals(3, near.size)
    }

    @Test
    fun priorityOrdersByRoomsThenName() {
        val list = listOf(
            Building("1", "Zeta", 0.0, 0.0, numberOfAvailableRooms = 3),
            Building("2", "Alpha", 0.0, 0.0, numberOfAvailableRooms = 3),
            Building("3", "Mid", 0.0, 0.0, numberOfAvailableRooms = 9),
            Building("4", "Null", 0.0, 0.0, numberOfAvailableRooms = null),
        ).sortedWith(MapLabelPriority.comparator)
        assertEquals(listOf("3", "2", "1", "4"), list.map { it.id })
    }

    @Test
    fun projectionNorthIsUpAndBearingRotates() {
        val north = MapLabelProjection.toScreenDp(-33.90, 151.23, -33.91, 151.23, 16f)
        assertTrue(north.y < 0f)
        val east = MapLabelProjection.toScreenDp(-33.91, 151.24, -33.91, 151.23, 16f, bearingDegrees = 90f)
        assertTrue(east.y < 0f) // facing east, east is up
    }
}
