package com.devsoc.freerooms.feature.map.data

import java.util.Locale
import kotlin.math.ceil

data class WalkingRoute(
    val points: List<LatLng>,
    val durationSeconds: Int,
    val distanceMeters: Int,
)

// "5 Mins (430m)" / "1 Min (80m)" / "18 Mins (1.4km)", matching the iOS directions sheet
fun formatWalkingSummary(durationSeconds: Int, distanceMeters: Int): String {
    val minutes = ceil(durationSeconds / 60.0).toInt().coerceAtLeast(1)
    val unit = if (minutes == 1) "Min" else "Mins"
    return "$minutes $unit (${formatDistance(distanceMeters)})"
}

fun formatDistance(distanceMeters: Int): String =
    if (distanceMeters >= 1000) {
        String.format(Locale.ROOT, "%.1fkm", distanceMeters / 1000.0)
    } else {
        "${distanceMeters}m"
    }
