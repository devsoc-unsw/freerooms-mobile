package com.devsoc.freerooms.feature.map.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.BottomSheetScaffold
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SheetValue
import androidx.compose.material3.Text
import androidx.compose.material3.rememberBottomSheetScaffoldState
import androidx.compose.material3.rememberStandardBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.devsoc.freerooms.core.ui.LocalAppUiSettings
import com.devsoc.freerooms.core.ui.ResponseState
import com.devsoc.freerooms.feature.buildings.data.Building
import com.devsoc.freerooms.feature.map.data.LatLng
import com.devsoc.freerooms.feature.map.data.MapViewModel
import com.devsoc.freerooms.feature.map.data.installMapboxAccessToken
import com.devsoc.freerooms.feature.map.data.mapboxAccessToken
import com.devsoc.freerooms.feature.map.data.toPoint
import com.devsoc.freerooms.feature.rooms.data.Room
import com.devsoc.freerooms.feature.rooms.data.RoomViewModel
import com.mapbox.maps.CameraBoundsOptions
import com.mapbox.maps.CoordinateBounds
import com.mapbox.maps.EdgeInsets
import com.mapbox.maps.ScreenCoordinate
import com.mapbox.maps.dsl.cameraOptions
import com.mapbox.maps.extension.compose.MapEffect
import com.mapbox.maps.extension.compose.MapboxMap
import com.mapbox.maps.extension.compose.animation.viewport.MapViewportState
import com.mapbox.maps.extension.compose.animation.viewport.rememberMapViewportState
import com.mapbox.maps.plugin.animation.MapAnimationOptions
import com.mapbox.maps.plugin.gestures.OnMapClickListener
import com.mapbox.maps.plugin.gestures.gestures
import com.mapbox.maps.plugin.locationcomponent.createDefault2DPuck
import com.mapbox.maps.plugin.locationcomponent.location
import com.mapbox.maps.MapboxMap as MapboxMapController

private val UnswKensington = LatLng(-33.9173, 151.2313)

private val UnswBounds = CoordinateBounds(
    LatLng(-33.9215, 151.2260).toPoint(),
    LatLng(-33.9135, 151.2370).toPoint(),
)

// Mapbox zoom is one below the equivalent Google Maps zoom (512px vs 256px world tiles)
private const val InitialZoom = 15.0
private const val MinZoom = 14.0
private const val MaxZoom = 19.0

private const val CameraMoveMs = 300L

// Ignore a map tap this soon after a building was picked, in case the tap reaches both handlers
private const val MarkerTapGuardMs = 300L

private val DirectionsSheetPeekHeight = 128.dp

private enum class MapSheetMode { None, Building, Directions }

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MapScreen(
    viewModel: MapViewModel,
    roomViewModel: RoomViewModel,
    modifier: Modifier = Modifier,
    onRoomClick: (String) -> Unit = {}
) {
    val context = LocalContext.current
    val accessToken = remember(context) { mapboxAccessToken(context) }
    if (accessToken == null) {
        MissingMapboxToken(modifier)
        return
    }
    // The first MapView can't be created without a token
    remember(accessToken) { installMapboxAccessToken(accessToken) }

    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val buildings = (uiState as? ResponseState.Success<List<Building>>)?.data.orEmpty()

    val roomsState by roomViewModel.uiState.collectAsStateWithLifecycle()

    val darkMode = LocalAppUiSettings.current.darkMode
    val locationPermission = rememberLocationPermissionState()
    val directions = rememberDirectionsController()

    // Saveable so the sheet is still open after coming back from a room
    var selectedBuildingId by rememberSaveable { mutableStateOf<String?>(null) }
    val selectedBuilding = buildings.firstOrNull { it.id == selectedBuildingId }

    val sheetMode = when {
        directions.active -> MapSheetMode.Directions
        selectedBuilding != null -> MapSheetMode.Building
        else -> MapSheetMode.None
    }

    val mapViewportState = rememberMapViewportState {
        setCameraOptions {
            center(UnswKensington.toPoint())
            zoom(InitialZoom)
            pitch(0.0)
            bearing(0.0)
        }
    }
    var mapController by remember { mutableStateOf<MapboxMapController?>(null) }
    var lastBuildingPickNanos by remember { mutableStateOf(0L) }
    val density = LocalDensity.current

    val sheetState = rememberStandardBottomSheetState(
        initialValue = SheetValue.Hidden,
        skipHiddenState = false,
    )
    val scaffoldState = rememberBottomSheetScaffoldState(bottomSheetState = sheetState)

    LaunchedEffect(sheetMode) {
        if (sheetMode == MapSheetMode.None) sheetState.hide() else sheetState.partialExpand()
    }

    // Swiping the sheet away closes whatever it was showing. Only a sheet that was
    // actually on screen counts, so the brief Hidden state while opening is ignored.
    LaunchedEffect(sheetState) {
        var wasShown = false
        snapshotFlow { sheetState.currentValue }
            .collect { value ->
                if (value == SheetValue.Hidden && wasShown) {
                    selectedBuildingId = null
                    directions.clear()
                }
                wasShown = value != SheetValue.Hidden
            }
    }

    // Frame the whole walk once the route arrives
    LaunchedEffect(directions.route) {
        val points = directions.route?.points ?: return@LaunchedEffect
        val padding = with(density) { 72.dp.toPx().toDouble() }
        val camera = mapViewportState.cameraForCoordinates(
            coordinates = points.map { it.toPoint() },
            coordinatesPadding = EdgeInsets(padding, padding, padding, padding),
        )
        mapViewportState.easeTo(camera, MapAnimationOptions.mapAnimationOptions { duration(CameraMoveMs) })
    }

    // Clipped so the sheet can't draw over the bottom nav bar
    BoxWithConstraints(modifier = modifier.fillMaxSize().clipToBounds()) {
        val buildingSheetPeekHeight = maxHeight * 0.5f
        // Like iOS, the expanded sheet stops short of the status bar
        val statusBarHeight = WindowInsets.statusBars.asPaddingValues().calculateTopPadding()
        val sheetMaxHeight = maxHeight - statusBarHeight - 40.dp

        fun selectBuilding(building: Building) {
            lastBuildingPickNanos = System.nanoTime()
            directions.clear()
            selectedBuildingId = building.id
            mapViewportState.centerAboveSheet(
                map = mapController,
                target = LatLng(building.lat, building.long),
                sheetHeightPx = with(density) { buildingSheetPeekHeight.toPx() },
            )
        }

        BottomSheetScaffold(
            scaffoldState = scaffoldState,
            // Never 0.dp: that collapses the Hidden and PartiallyExpanded anchors together
            sheetPeekHeight = if (sheetMode == MapSheetMode.Directions) {
                DirectionsSheetPeekHeight
            } else {
                buildingSheetPeekHeight
            },
            sheetShape = RoundedCornerShape(topStart = 20.dp, topEnd = 20.dp),
            sheetContainerColor = MaterialTheme.colorScheme.background,
            sheetDragHandle = { MapSheetDragHandle() },
            sheetContent = {
                when (sheetMode) {
                    MapSheetMode.Building -> {
                        val building = selectedBuilding ?: return@BottomSheetScaffold
                        val rooms = (roomsState as? ResponseState.Success<List<Room>>)?.data
                            ?.filter { room -> room.buildingId == building.id }
                            ?.sortedBy { room -> room.name }
                            .orEmpty()

                        BuildingMapSheetContent(
                            building = building,
                            rooms = rooms,
                            roomsLoading = roomsState is ResponseState.Loading,
                            onClose = { selectedBuildingId = null },
                            onGetDirections = {
                                selectedBuildingId = null
                                directions.start(building)
                            },
                            onRoomClick = { room -> onRoomClick(room.id) },
                            modifier = Modifier
                                .fillMaxWidth()
                                .heightIn(max = sheetMaxHeight),
                        )
                    }
                    MapSheetMode.Directions -> DirectionsSheetContent(
                        route = directions.route,
                        loading = directions.loading,
                        failed = directions.failed,
                        onClose = { directions.clear() },
                        onOpenInMaps = { directions.openInMaps() },
                    )
                    // BottomSheetScaffold needs some content to measure while hidden
                    MapSheetMode.None -> Box(Modifier.fillMaxWidth().padding(1.dp))
                }
            },
        ) {
            Box(modifier = Modifier.fillMaxSize()) {
                MapboxMap(
                    modifier = Modifier.fillMaxSize(),
                    mapViewportState = mapViewportState,
                    compass = {},
                    scaleBar = {},
                    style = { BasemapStyle(darkMode) },
                    onMapClickListener = OnMapClickListener {
                        val justPickedBuilding =
                            System.nanoTime() - lastBuildingPickNanos < MarkerTapGuardMs * 1_000_000
                        if (sheetMode == MapSheetMode.Building && !justPickedBuilding) {
                            selectedBuildingId = null
                        }
                        false
                    },
                ) {
                    MapEffect(Unit) { mapView ->
                        mapController = mapView.mapboxMap
                        mapView.mapboxMap.setBounds(
                            CameraBoundsOptions.Builder()
                                .bounds(UnswBounds)
                                .minZoom(MinZoom)
                                .maxZoom(MaxZoom)
                                .build()
                        )
                        mapView.gestures.pitchEnabled = false
                    }

                    MapEffect(locationPermission.granted) { mapView ->
                        mapView.location.updateSettings {
                            enabled = locationPermission.granted
                            locationPuck = createDefault2DPuck(withBearing = false)
                            puckBearingEnabled = false
                        }
                    }

                    // Composed before the markers so the route line sits beneath them
                    directions.route?.let { WalkingRoutePolyline(it) }

                    BuildingMarkers(
                        buildings = buildings,
                        mapViewportState = mapViewportState,
                        selectedBuildingId = selectedBuildingId ?: directions.destination?.id,
                        darkMode = darkMode,
                        onBuildingClick = ::selectBuilding,
                    )
                }

                MapSearchBar(
                    buildings = buildings,
                    onBuildingSelected = ::selectBuilding,
                    modifier = Modifier
                        .align(Alignment.TopCenter)
                        .statusBarsPadding()
                        .padding(horizontal = 16.dp, vertical = 8.dp),
                )
            }
        }
    }
}

@Composable
private fun MissingMapboxToken(modifier: Modifier = Modifier) {
    Box(modifier = modifier.fillMaxSize().padding(24.dp), contentAlignment = Alignment.Center) {
        Text(
            text = "Map unavailable: add MAPBOX_ACCESS_TOKEN to local.properties and rebuild.",
            color = MaterialTheme.colorScheme.onBackground,
        )
    }
}

// Moves the camera so [target] sits in the middle of the map area left visible above the sheet
private fun MapViewportState.centerAboveSheet(
    map: MapboxMapController?,
    target: LatLng,
    sheetHeightPx: Float,
) {
    val center = if (map == null) {
        target.toPoint()
    } else {
        val targetPixel = map.pixelForCoordinate(target.toPoint())
        map.coordinateForPixel(
            ScreenCoordinate(targetPixel.x, targetPixel.y + sheetHeightPx / 2.0)
        )
    }
    easeTo(
        cameraOptions { center(center) },
        MapAnimationOptions.mapAnimationOptions { duration(CameraMoveMs) },
    )
}
