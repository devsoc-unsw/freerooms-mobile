package com.devsoc.freerooms.feature.map.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.devsoc.freerooms.core.ui.FR_Orange
import com.devsoc.freerooms.feature.map.data.WalkingRoute
import com.devsoc.freerooms.feature.map.data.toPoint
import com.mapbox.maps.extension.compose.MapboxMapComposable
import com.mapbox.maps.extension.compose.annotation.generated.PolylineAnnotationGroup
import com.mapbox.maps.plugin.annotation.AnnotationConfig
import com.mapbox.maps.plugin.annotation.generated.PolylineAnnotationOptions
import com.mapbox.maps.extension.style.layers.properties.generated.LineCap
import com.mapbox.maps.extension.style.layers.properties.generated.LineJoin

// Orange walking route line, as in the iOS directions view. Drawn beneath the building markers.
@Composable
@MapboxMapComposable
fun WalkingRoutePolyline(
    route: WalkingRoute,
    color: Color = FR_Orange,
    width: Dp = 6.dp,
) {
    val options = remember(route, color, width) {
        listOf(
            PolylineAnnotationOptions()
                .withPoints(route.points.map { it.toPoint() })
                .withLineColor(color.toArgb())
                .withLineWidth(width.value.toDouble())
        )
    }
    PolylineAnnotationGroup(
        annotations = options,
        annotationConfig = AnnotationConfig(belowLayerId = BUILDING_MARKER_LAYER_ID),
    ) {
        lineCap = LineCap.ROUND
        lineJoin = LineJoin.ROUND
    }
}
