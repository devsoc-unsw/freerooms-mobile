package com.devsoc.freerooms.feature.map.ui

import androidx.compose.runtime.Composable
import com.mapbox.maps.extension.compose.style.BooleanValue
import com.mapbox.maps.extension.compose.style.MapboxStyleComposable
import com.mapbox.maps.extension.compose.style.standard.LightPresetValue
import com.mapbox.maps.extension.compose.style.standard.MapboxStandardStyle
import com.mapbox.maps.extension.compose.style.standard.rememberStandardStyleState

// Mapbox Standard with the flat day look in light mode and the night preset in dark mode.
// POI, transit and landmark labels are hidden so labelling is left to our building markers.
@Composable
@MapboxStyleComposable
fun BasemapStyle(darkMode: Boolean) {
    val styleState = rememberStandardStyleState {
        configurationsState.apply {
            lightPreset = if (darkMode) LightPresetValue.NIGHT else LightPresetValue.DAY
            showPointOfInterestLabels = BooleanValue(false)
            showTransitLabels = BooleanValue(false)
            showLandmarkIcons = BooleanValue(false)
            show3dObjects = BooleanValue(false)
        }
    }
    MapboxStandardStyle(standardStyleState = styleState)
}
