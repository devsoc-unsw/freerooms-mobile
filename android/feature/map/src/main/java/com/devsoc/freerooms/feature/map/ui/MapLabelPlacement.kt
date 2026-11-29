package com.devsoc.freerooms.feature.map.ui

import com.devsoc.freerooms.feature.buildings.data.Building
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.tan

/*
 * Pure (Android-free) label placement for the map, modelled on Apple Maps:
 * labels are placed greedily in priority order and a label is hidden when its
 * rectangle would overlap an already placed label or any other building's dot.
 *
 * All coordinates are screen-space dp. Only relative positions matter, so the
 * origin is arbitrary (panning is a pure translation and never changes the result;
 * only zoom and bearing do).
 */

/** Axis-aligned rectangle in screen dp. */
data class LabelRect(val left: Float, val top: Float, val right: Float, val bottom: Float) {
    fun intersects(other: LabelRect): Boolean =
        left < other.right && other.left < right && top < other.bottom && other.top < bottom

    fun inflate(by: Float): LabelRect = LabelRect(left - by, top - by, right + by, bottom + by)
}

/** A building's dot centre ([x], [y]) and the measured size of its name label. */
data class LabelCandidate(
    val id: String,
    val x: Float,
    val y: Float,
    val dotRadius: Float,
    val labelWidth: Float,
    val labelHeight: Float,
)

data class LabelPlacementConfig(
    /** Gap between the bottom of the dot and the top of the label text. */
    val labelGap: Float = 2f,
    /** Extra clearance around each label when testing label-vs-label collisions. */
    val labelPadding: Float = 2f,
    /** Extra clearance around each dot when testing label-vs-dot collisions. */
    val dotPadding: Float = 1f,
    /**
     * Extra clearance (from other labels) required for a label that is NOT currently visible to appear.
     * Labels that are already visible don't pay it, so a label sitting right at the
     * collision threshold doesn't flicker on/off during a pinch-zoom.
     */
    val hysteresis: Float = 3f,
)

/** Rectangle of the label text: centred horizontally under the dot. */
fun labelRectFor(candidate: LabelCandidate, config: LabelPlacementConfig = LabelPlacementConfig()): LabelRect {
    val top = candidate.y + candidate.dotRadius + config.labelGap
    val halfWidth = candidate.labelWidth / 2f
    return LabelRect(
        left = candidate.x - halfWidth,
        top = top,
        right = candidate.x + halfWidth,
        bottom = top + candidate.labelHeight,
    )
}

fun dotRectFor(candidate: LabelCandidate): LabelRect = LabelRect(
    candidate.x - candidate.dotRadius,
    candidate.y - candidate.dotRadius,
    candidate.x + candidate.dotRadius,
    candidate.y + candidate.dotRadius,
)

/**
 * Greedy collision-based label culling.
 *
 * @param candidatesInPriorityOrder highest priority first.
 * @param forcedIds labels that are always shown and placed before everything else (e.g. the selected building).
 * @param previouslyVisible the labels visible after the previous run (used for hysteresis).
 * @return ids of the labels that should be visible.
 */
fun placeLabels(
    candidatesInPriorityOrder: List<LabelCandidate>,
    forcedIds: Set<String> = emptySet(),
    previouslyVisible: Set<String> = emptySet(),
    config: LabelPlacementConfig = LabelPlacementConfig(),
): Set<String> {
    val dots = candidatesInPriorityOrder.map { it.id to dotRectFor(it).inflate(config.dotPadding) }
    val placed = ArrayList<LabelRect>(candidatesInPriorityOrder.size)
    val visible = LinkedHashSet<String>()

    val forced = candidatesInPriorityOrder.filter { it.id in forcedIds }
    for (candidate in forced) {
        placed += labelRectFor(candidate, config).inflate(config.labelPadding)
        visible += candidate.id
    }

    for (candidate in candidatesInPriorityOrder) {
        if (candidate.id in visible) continue
        val base = labelRectFor(candidate, config)
        val test = if (candidate.id in previouslyVisible) base else base.inflate(config.hysteresis)

        val hitsLabel = placed.any { it.intersects(test) }
        if (hitsLabel) continue
        // Hysteresis only applies against labels; dots are tested with the bare rect.
        val hitsDot = dots.any { (id, dot) -> id != candidate.id && dot.intersects(base) }
        if (hitsDot) continue

        placed += base.inflate(config.labelPadding)
        visible += candidate.id
    }
    return visible
}

/**
 * Label priority. Change [score] (or pass a different comparator to BuildingMarkers)
 * to tune which names win collisions. The selected building always wins regardless.
 */
object MapLabelPriority {
    fun score(building: Building): Double = (building.numberOfAvailableRooms ?: 0).toDouble()

    val comparator: Comparator<Building> =
        compareByDescending<Building> { score(it) }
            .thenBy { it.name }
            .thenBy { it.id }
}

/** Screen point in dp. */
data class ScreenPoint(val x: Float, val y: Float)

/**
 * Web-Mercator projection matching Mapbox (world is 512dp wide at zoom 0, so Mapbox zoom N
 * looks like Google zoom N + 1), relative to an origin and rotated by the camera bearing.
 * Tilt is ignored. Done in doubles relative to the origin so precision holds at high zoom.
 */
object MapLabelProjection {
    private const val WORLD_SIZE_DP = 512.0

    private fun mercatorX(lng: Double): Double = (lng + 180.0) / 360.0

    private fun mercatorY(lat: Double): Double {
        val clamped = lat.coerceIn(-85.05112878, 85.05112878)
        val rad = clamped * PI / 180.0
        return 0.5 - ln(tan(PI / 4.0 + rad / 2.0)) / (2.0 * PI)
    }

    fun toScreenDp(
        lat: Double,
        lng: Double,
        originLat: Double,
        originLng: Double,
        zoom: Float,
        bearingDegrees: Float = 0f,
    ): ScreenPoint {
        val scale = WORLD_SIZE_DP * 2.0.pow(zoom.toDouble())
        val dx = (mercatorX(lng) - mercatorX(originLng)) * scale
        val dy = (mercatorY(lat) - mercatorY(originLat)) * scale
        if (bearingDegrees == 0f) return ScreenPoint(dx.toFloat(), dy.toFloat())
        val theta = bearingDegrees * PI / 180.0
        val c = cos(theta)
        val s = sin(theta)
        return ScreenPoint((dx * c + dy * s).toFloat(), (-dx * s + dy * c).toFloat())
    }
}
