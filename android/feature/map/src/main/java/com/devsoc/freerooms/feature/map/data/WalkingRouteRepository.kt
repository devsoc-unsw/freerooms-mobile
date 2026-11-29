package com.devsoc.freerooms.feature.map.data

import android.content.Context
import android.util.Log
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale
import kotlin.math.roundToInt

// Fetches walking routes from the Mapbox Directions API (walking profile).
class WalkingRouteRepository(private val accessToken: String?) {

    suspend fun fetchWalkingRoute(origin: LatLng, destination: LatLng): WalkingRoute? {
        if (accessToken.isNullOrBlank()) {
            Log.w(TAG, "No Mapbox access token available")
            return null
        }
        return withContext(Dispatchers.IO) {
            try {
                val connection = (URL(requestUrl(origin, destination, accessToken)).openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 10_000
                    readTimeout = 10_000
                }
                try {
                    val code = connection.responseCode
                    if (code !in 200..299) {
                        val error = connection.errorStream?.bufferedReader()?.use { it.readText() }
                        Log.w(TAG, "Directions API HTTP $code: $error")
                        return@withContext null
                    }
                    val body = connection.inputStream.bufferedReader().use { it.readText() }
                    parseRoute(body)
                } finally {
                    connection.disconnect()
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Failed to fetch walking route", e)
                null
            }
        }
    }

    // Default geometry encoding is polyline (5 decimals), which decodePolyline understands
    private fun requestUrl(origin: LatLng, destination: LatLng, token: String): String {
        val coordinates = String.format(
            Locale.ROOT,
            "%.6f,%.6f;%.6f,%.6f",
            origin.longitude, origin.latitude, destination.longitude, destination.latitude,
        )
        return "$ENDPOINT/$coordinates?geometries=polyline&overview=full&access_token=$token"
    }

    private fun parseRoute(body: String): WalkingRoute? {
        val route = JSONObject(body).optJSONArray("routes")?.optJSONObject(0) ?: return null
        val points = decodePolyline(route.optString("geometry"))
        if (points.isEmpty()) return null
        return WalkingRoute(
            points = points,
            durationSeconds = route.optDouble("duration", 0.0).roundToInt(),
            distanceMeters = route.optDouble("distance", 0.0).roundToInt(),
        )
    }

    companion object {
        private const val TAG = "WalkingRouteRepository"
        private const val ENDPOINT = "https://api.mapbox.com/directions/v5/mapbox/walking"

        fun fromManifest(context: Context): WalkingRouteRepository =
            WalkingRouteRepository(mapboxAccessToken(context))
    }
}
