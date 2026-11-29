package com.devsoc.freerooms.feature.map.ui

import android.Manifest
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import com.devsoc.freerooms.feature.map.data.hasLocationPermission

@Stable
class LocationPermissionState internal constructor(initiallyGranted: Boolean) {
    // true if either fine or coarse location has been granted
    var granted by mutableStateOf(initiallyGranted)
        internal set

    internal var launch: () -> Unit = {}

    fun request() {
        if (!granted) launch()
    }
}

private val LocationPermissions = arrayOf(
    Manifest.permission.ACCESS_FINE_LOCATION,
    Manifest.permission.ACCESS_COARSE_LOCATION,
)

// Requests location permission once when first shown (fine, with coarse as the fallback the
// system offers via "approximate"). Use `granted` for MapProperties(isMyLocationEnabled = ...).
@Composable
fun rememberLocationPermissionState(requestOnFirstShow: Boolean = true): LocationPermissionState {
    val context = LocalContext.current
    val state = remember { LocationPermissionState(hasLocationPermission(context)) }
    val launcher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { results ->
        state.granted = results.values.any { it } || hasLocationPermission(context)
    }
    state.launch = { launcher.launch(LocationPermissions) }

    var asked by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        // re-sync in case permission changed while we were away (e.g. via system settings)
        state.granted = hasLocationPermission(context)
        if (requestOnFirstShow && !asked && !state.granted) {
            asked = true
            state.request()
        }
    }
    return state
}
