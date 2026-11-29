package com.devsoc.freerooms.feature.map.ui

import android.graphics.Bitmap
import android.graphics.Paint
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.graphics.createBitmap
import com.devsoc.freerooms.feature.buildings.data.Building
import com.mapbox.geojson.Point
import com.mapbox.maps.extension.compose.DisposableMapEffect
import com.mapbox.maps.extension.compose.MapboxMapComposable
import com.mapbox.maps.extension.compose.animation.viewport.MapViewportState
import com.mapbox.maps.plugin.annotation.AnnotationConfig
import com.mapbox.maps.plugin.annotation.annotations
import com.mapbox.maps.plugin.annotation.generated.OnPointAnnotationClickListener
import com.mapbox.maps.plugin.annotation.generated.PointAnnotation
import com.mapbox.maps.plugin.annotation.generated.PointAnnotationManager
import com.mapbox.maps.plugin.annotation.generated.PointAnnotationOptions
import com.mapbox.maps.plugin.annotation.generated.createPointAnnotationManager
import com.mapbox.maps.extension.style.layers.properties.generated.IconAnchor
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.flow.map
import kotlin.math.ceil
import kotlin.math.max

/** Id of the symbol layer holding the building markers; the route line is drawn beneath it. */
const val BUILDING_MARKER_LAYER_ID = "freerooms-building-markers"

/** Visual / behavioural tuning knobs for building markers. */
object BuildingMarkerStyle {
    /** Below this (Mapbox) zoom no labels are shown (except the selected building's). */
    const val MIN_LABEL_ZOOM = 14.5f

    /** Label fade in/out duration. */
    const val LABEL_FADE_MS = 180

    val DotDiameter = 17.dp
    const val SELECTED_DOT_SCALE = 1.8f
    val DotRing = 2.5.dp
    val SelectedDotRing = 3.dp
    val DotShadowRadius = 3.dp
    val DotShadowOffsetY = 1.dp

    val LabelFontSize = 12.sp
    val LabelLineHeight = 14.sp
    val LabelMaxWidth = 120.dp
    const val LABEL_MAX_LINES = 2

    /** Gap between the dot's bottom edge and the label text. */
    val LabelGap = 2.dp

    /** Transparent padding around the text in the label bitmap so the halo isn't clipped. */
    val LabelHaloPadding = 3.dp
    val LabelHaloStroke = 3.dp

    val placement = LabelPlacementConfig(
        labelGap = 2f, // keep equal to LabelGap (dp)
        labelPadding = 2f,
        dotPadding = 1f,
        hysteresis = 3f,
    )
}

private const val DOT_SHADOW_ALPHA = 0.35f
private val LightModeLabelText = Color(0xFF1C1C1E)

// Symbol sort keys: higher draws on top. Dots always sit above labels.
private const val LABEL_SORT_KEY = 1.0
private const val SELECTED_LABEL_SORT_KEY = 2.0
private const val DOT_SORT_KEY = 3.0
private const val SELECTED_DOT_SORT_KEY = 4.0

/** Measured label: the text layout plus its tight (ink) size in dp for collision tests. */
private class MeasuredLabel(
    val layout: TextLayoutResult,
    val tightWidthDp: Float,
    val heightDp: Float,
)

/**
 * Apple-Maps style building markers: a coloured dot per building (always visible) and a
 * name label below it whose visibility is decided by zoom + screen-space collision culling
 * (see [placeLabels]). Bitmaps are rendered once per building / state and cached; camera
 * movement only updates label visibility, and labels fade by updating their opacity in place.
 *
 * Everything lives in one symbol layer with overlap allowed, so Mapbox's own collision
 * detection never hides a marker behind our label culling.
 */
@Composable
@MapboxMapComposable
fun BuildingMarkers(
    buildings: List<Building>,
    mapViewportState: MapViewportState,
    selectedBuildingId: String?,
    darkMode: Boolean,
    onBuildingClick: (Building) -> Unit,
    minLabelZoom: Float = BuildingMarkerStyle.MIN_LABEL_ZOOM,
    labelPriority: Comparator<Building> = MapLabelPriority.comparator,
) {
    val density = LocalDensity.current
    val textMeasurer = rememberTextMeasurer()
    val currentOnClick by rememberUpdatedState(onBuildingClick)

    val labels: Map<String, MeasuredLabel> = remember(buildings, density, textMeasurer) {
        buildings.associate { it.id to measureLabel(textMeasurer, it.name, density) }
    }

    var visibleLabelIds by remember { mutableStateOf(emptySet<String>()) }

    LaunchedEffect(buildings, labels, selectedBuildingId, minLabelZoom, labelPriority, density) {
        val ordered = buildings.filter { it.id in labels }.sortedWith(labelPriority)
        val origin = ordered.firstOrNull() ?: run {
            visibleLabelIds = emptySet()
            return@LaunchedEffect
        }
        val baseRadius = BuildingMarkerStyle.DotDiameter.value / 2f
        val selectedRadius = baseRadius * BuildingMarkerStyle.SELECTED_DOT_SCALE

        snapshotFlow { mapViewportState.cameraState }
            .filterNotNull()
            .map { it.zoom.toFloat() to it.bearing.toFloat() }
            .distinctUntilChanged()
            .collect { (zoom, bearing) ->
                visibleLabelIds = if (zoom < minLabelZoom) {
                    setOfNotNull(selectedBuildingId?.takeIf { id -> ordered.any { it.id == id } })
                } else {
                    val candidates = ordered.map { b ->
                        val p = MapLabelProjection.toScreenDp(
                            b.lat, b.long, origin.lat, origin.long, zoom, bearing,
                        )
                        val label = labels.getValue(b.id)
                        LabelCandidate(
                            id = b.id,
                            x = p.x,
                            y = p.y,
                            dotRadius = if (b.id == selectedBuildingId) selectedRadius else baseRadius,
                            labelWidth = label.tightWidthDp,
                            labelHeight = label.heightDp,
                        )
                    }
                    placeLabels(
                        candidatesInPriorityOrder = candidates,
                        forcedIds = setOfNotNull(selectedBuildingId),
                        previouslyVisible = visibleLabelIds,
                        config = BuildingMarkerStyle.placement,
                    )
                }
            }
    }

    // Annotation id -> building, rebuilt together with the annotations
    val buildingByAnnotationId = remember { HashMap<String, Building>() }
    var manager by remember { mutableStateOf<PointAnnotationManager?>(null) }

    DisposableMapEffect(Unit) { mapView ->
        val created = mapView.annotations
            .createPointAnnotationManager(AnnotationConfig(layerId = BUILDING_MARKER_LAYER_ID))
            .apply {
                iconAllowOverlap = true
                iconIgnorePlacement = true
                addClickListener(
                    OnPointAnnotationClickListener { annotation ->
                        val building = buildingByAnnotationId[annotation.id]
                        if (building != null) currentOnClick(building)
                        building != null
                    }
                )
            }
        manager = created
        onDispose {
            manager = null
            buildingByAnnotationId.clear()
            mapView.annotations.removeAnnotationManager(created)
        }
    }

    // Current label opacity per building, kept across rebuilds so labels don't blink when selection changes
    val labelAlpha = remember { HashMap<String, Float>() }
    var labelAnnotations by remember { mutableStateOf<Map<String, PointAnnotation>>(emptyMap()) }

    val dotBitmaps = remember(density) { HashMap<Pair<Int, Boolean>, Bitmap>() }
    val labelBitmaps = remember(labels, darkMode, density) { HashMap<Pair<String, Boolean>, Bitmap>() }

    LaunchedEffect(manager, buildings, labels, selectedBuildingId, darkMode, density) {
        val m = manager ?: return@LaunchedEffect
        val options = ArrayList<PointAnnotationOptions>(buildings.size * 2)
        val owners = ArrayList<Pair<Building, Boolean>>(buildings.size * 2)

        buildings.forEach { building ->
            val isSelected = building.id == selectedBuildingId
            val point = Point.fromLngLat(building.long, building.lat)
            val dotColour = capacityColour(building.numberOfAvailableRooms)

            val dot = dotBitmaps.getOrPut(dotColour.toArgb() to isSelected) {
                renderDotBitmap(dotColour, isSelected, density)
            }
            options += PointAnnotationOptions()
                .withPoint(point)
                .withIconImage(dot)
                .withIconAnchor(IconAnchor.CENTER)
                .withSymbolSortKey(if (isSelected) SELECTED_DOT_SORT_KEY else DOT_SORT_KEY)
            owners += building to false

            val label = labels[building.id]
            if (label != null) {
                val labelBitmap = labelBitmaps.getOrPut(building.id to isSelected) {
                    renderLabelBitmap(label.layout, darkMode, isSelected, density)
                }
                options += PointAnnotationOptions()
                    .withPoint(point)
                    .withIconImage(labelBitmap)
                    // Bitmap has transparent top inset so its top-centre sits on the dot centre.
                    .withIconAnchor(IconAnchor.TOP)
                    .withIconOpacity((labelAlpha[building.id] ?: 0f).toDouble())
                    .withSymbolSortKey(if (isSelected) SELECTED_LABEL_SORT_KEY else LABEL_SORT_KEY)
                owners += building to true
            }
        }

        m.deleteAll()
        val created = m.create(options)
        buildingByAnnotationId.clear()
        val labelsById = HashMap<String, PointAnnotation>()
        created.forEachIndexed { index, annotation ->
            val (building, isLabel) = owners[index]
            buildingByAnnotationId[annotation.id] = building
            if (isLabel) labelsById[building.id] = annotation
        }
        labelAnnotations = labelsById
    }

    LaunchedEffect(manager, labelAnnotations, visibleLabelIds) {
        val m = manager ?: return@LaunchedEffect
        val annotations = labelAnnotations
        if (annotations.isEmpty()) return@LaunchedEffect

        val start = annotations.mapValues { (id, _) -> labelAlpha[id] ?: 0f }
        val target = annotations.mapValues { (id, _) -> if (id in visibleLabelIds) 1f else 0f }
        if (annotations.keys.all { start.getValue(it) == target.getValue(it) }) return@LaunchedEffect

        val startNanos = withFrameNanos { it }
        do {
            val elapsedMs = (withFrameNanos { it } - startNanos) / 1_000_000f
            val t = (elapsedMs / BuildingMarkerStyle.LABEL_FADE_MS).coerceIn(0f, 1f)
            annotations.forEach { (id, annotation) ->
                val from = start.getValue(id)
                val alpha = from + (target.getValue(id) - from) * t
                labelAlpha[id] = alpha
                annotation.iconOpacity = alpha.toDouble()
            }
            m.update(annotations.values.toList())
        } while (t < 1f)
    }
}

private fun labelStyle(): TextStyle = TextStyle(
    fontSize = BuildingMarkerStyle.LabelFontSize,
    lineHeight = BuildingMarkerStyle.LabelLineHeight,
    fontWeight = FontWeight.SemiBold,
    textAlign = TextAlign.Center,
)

private fun measureLabel(textMeasurer: TextMeasurer, name: String, density: Density): MeasuredLabel {
    val maxWidthPx = with(density) { BuildingMarkerStyle.LabelMaxWidth.roundToPx() }
    val layout = textMeasurer.measure(
        text = name,
        style = labelStyle(),
        overflow = TextOverflow.Ellipsis,
        maxLines = BuildingMarkerStyle.LABEL_MAX_LINES,
        constraints = Constraints(maxWidth = maxWidthPx),
        density = density,
    )
    var inkWidthPx = 0f
    for (line in 0 until layout.lineCount) {
        inkWidthPx = max(inkWidthPx, layout.getLineRight(line) - layout.getLineLeft(line))
    }
    return MeasuredLabel(
        layout = layout,
        tightWidthDp = inkWidthPx / density.density,
        heightDp = layout.size.height / density.density,
    )
}

private fun dotRadiusPx(selected: Boolean, density: Density): Float {
    val diameter = with(density) { BuildingMarkerStyle.DotDiameter.toPx() }
    return diameter / 2f * if (selected) BuildingMarkerStyle.SELECTED_DOT_SCALE else 1f
}

// Bitmaps are drawn in device pixels: Mapbox scales added images by the map's pixel ratio
// (the display density), so they come out at their intended dp size.
private fun renderDotBitmap(fill: Color, selected: Boolean, density: Density): Bitmap {
    val radius = dotRadiusPx(selected, density)
    val ring = with(density) {
        (if (selected) BuildingMarkerStyle.SelectedDotRing else BuildingMarkerStyle.DotRing).toPx()
    }
    val shadowRadius = with(density) { BuildingMarkerStyle.DotShadowRadius.toPx() }
    val shadowDy = with(density) { BuildingMarkerStyle.DotShadowOffsetY.toPx() }
    // Symmetric padding keeps the dot centred in the bitmap so the centre anchor is exact.
    val pad = shadowRadius + shadowDy
    val size = ceil((radius + pad) * 2f).toInt()
    val c = size / 2f

    val bitmap = createBitmap(size, size)
    val canvas = android.graphics.Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = android.graphics.Color.WHITE
        setShadowLayer(shadowRadius, 0f, shadowDy, Color.Black.copy(alpha = DOT_SHADOW_ALPHA).toArgb())
    }
    canvas.drawCircle(c, c, radius, paint)
    paint.clearShadowLayer()
    paint.color = fill.toArgb()
    canvas.drawCircle(c, c, radius - ring, paint)
    return bitmap
}

private fun renderLabelBitmap(
    layout: TextLayoutResult,
    darkMode: Boolean,
    selected: Boolean,
    density: Density,
): Bitmap {
    val haloPad = with(density) { BuildingMarkerStyle.LabelHaloPadding.toPx() }
    val gap = with(density) { BuildingMarkerStyle.LabelGap.toPx() }
    val haloStroke = with(density) { BuildingMarkerStyle.LabelHaloStroke.toPx() }
    // Text top lands at dotCentre + radius + gap; the halo padding lives just above it.
    val topInset = max(0f, dotRadiusPx(selected, density) + gap - haloPad)

    val width = ceil(layout.size.width + haloPad * 2f).toInt()
    val height = ceil(topInset + layout.size.height + haloPad * 2f).toInt()

    val textColour = if (darkMode) Color.White else LightModeLabelText
    val haloColour = if (darkMode) Color.Black.copy(alpha = 0.45f) else Color.White.copy(alpha = 0.9f)
    val shadow = if (darkMode) {
        Shadow(color = Color.Black.copy(alpha = 0.6f), offset = Offset(0f, density.density), blurRadius = 2f * density.density)
    } else {
        null
    }

    val image = ImageBitmap(width, height)
    CanvasDrawScope().draw(
        density = density,
        layoutDirection = LayoutDirection.Ltr,
        canvas = Canvas(image),
        size = Size(width.toFloat(), height.toFloat()),
    ) {
        translate(left = haloPad, top = topInset + haloPad) {
            drawText(
                textLayoutResult = layout,
                color = haloColour,
                drawStyle = Stroke(width = haloStroke, join = StrokeJoin.Round),
            )
            drawText(
                textLayoutResult = layout,
                color = textColour,
                shadow = shadow,
                // Must be explicit: a null drawStyle keeps the Stroke from the halo pass
                drawStyle = Fill,
            )
        }
    }
    return image.asAndroidBitmap()
}
