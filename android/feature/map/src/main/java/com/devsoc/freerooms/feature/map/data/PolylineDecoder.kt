package com.devsoc.freerooms.feature.map.data


// Decodes Google's encoded polyline format
// https://developers.google.com/maps/documentation/utilities/polylinealgorithm
fun decodePolyline(encoded: String): List<LatLng> {
    val points = mutableListOf<LatLng>()
    var index = 0
    var lat = 0
    var lng = 0

    fun nextValue(): Int? {
        var result = 0
        var shift = 0
        while (index < encoded.length) {
            val b = encoded[index++].code - 63
            result = result or ((b and 0x1f) shl shift)
            shift += 5
            if (b < 0x20) {
                return if (result and 1 != 0) (result shr 1).inv() else result shr 1
            }
        }
        return null // truncated input
    }

    while (index < encoded.length) {
        val dLat = nextValue() ?: break
        val dLng = nextValue() ?: break
        lat += dLat
        lng += dLng
        points += LatLng(lat / 1e5, lng / 1e5)
    }
    return points
}
