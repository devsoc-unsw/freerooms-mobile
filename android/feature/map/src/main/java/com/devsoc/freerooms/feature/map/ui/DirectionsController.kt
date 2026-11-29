package com.devsoc.freerooms.feature.map.ui

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import com.devsoc.freerooms.feature.buildings.data.Building
import com.devsoc.freerooms.feature.map.data.WalkingRoute
import com.devsoc.freerooms.feature.map.data.WalkingRouteRepository
import com.devsoc.freerooms.feature.map.data.currentLatLng
import com.devsoc.freerooms.feature.map.data.openExternalWalkingDirections
import com.devsoc.freerooms.feature.map.data.LatLng
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.launch

// Ties location + Routes API together for the "Get Directions" flow
@Stable
class DirectionsController internal constructor(
    private val context: Context,
    private val scope: CoroutineScope,
    private val repository: WalkingRouteRepository,
) {
    var destination by mutableStateOf<Building?>(null)
        private set
    var route by mutableStateOf<WalkingRoute?>(null)
        private set
    var loading by mutableStateOf(false)
        private set
    var failed by mutableStateOf(false)
        private set

    // true from start() until clear(); use it to show the directions sheet
    val active: Boolean get() = destination != null

    private var job: Job? = null

    fun start(building: Building) {
        job?.cancel()
        destination = building
        route = null
        failed = false
        loading = true
        job = scope.launch {
            val origin = currentLatLng(context)
            val result = origin?.let {
                repository.fetchWalkingRoute(it, LatLng(building.lat, building.long))
            }
            ensureActive()
            route = result
            failed = result == null
            loading = false
        }
    }

    fun openInMaps() {
        val target = destination ?: return
        openExternalWalkingDirections(context, LatLng(target.lat, target.long))
    }

    fun clear() {
        job?.cancel()
        job = null
        destination = null
        route = null
        loading = false
        failed = false
    }
}

@Composable
fun rememberDirectionsController(): DirectionsController {
    val context = LocalContext.current.applicationContext
    val scope = rememberCoroutineScope()
    return remember(context, scope) {
        DirectionsController(context, scope, WalkingRouteRepository.fromManifest(context))
    }
}
