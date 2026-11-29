package com.devsoc.freerooms.feature.map.data

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.util.Log
import androidx.core.content.ContextCompat
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource
import com.google.android.gms.tasks.Task
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

fun hasLocationPermission(context: Context): Boolean =
    listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        .any { ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED }

// Current device location, or null if permission is missing / location is unavailable
@SuppressLint("MissingPermission")
suspend fun currentLatLng(context: Context): LatLng? {
    if (!hasLocationPermission(context)) return null
    return try {
        val client = LocationServices.getFusedLocationProviderClient(context)
        val tokenSource = CancellationTokenSource()
        val location = client
            .getCurrentLocation(Priority.PRIORITY_HIGH_ACCURACY, tokenSource.token)
            .awaitOrNull { tokenSource.cancel() }
            ?: client.lastLocation.awaitOrNull()
        location?.let { LatLng(it.latitude, it.longitude) }
    } catch (e: CancellationException) {
        throw e
    } catch (e: Exception) {
        Log.w("LocationProvider", "Failed to get location", e)
        null
    }
}

private suspend fun Task<Location>.awaitOrNull(onCancel: () -> Unit = {}): Location? =
    suspendCancellableCoroutine { cont ->
        addOnCompleteListener { task ->
            if (cont.isActive) cont.resume(if (task.isSuccessful) task.result else null)
        }
        cont.invokeOnCancellation { onCancel() }
    }
