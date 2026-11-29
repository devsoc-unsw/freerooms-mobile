package com.devsoc.freerooms.feature.map.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.devsoc.freerooms.feature.map.data.WalkingRoute
import com.devsoc.freerooms.feature.map.data.formatWalkingSummary

// Compact sheet shown while directions are active: "5 Mins (430m)" plus a round close button
@Composable
fun DirectionsSheetContent(
    route: WalkingRoute?,
    loading: Boolean,
    failed: Boolean,
    onClose: () -> Unit,
    onOpenInMaps: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = MaterialTheme.colorScheme
    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = 64.dp)
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(modifier = Modifier.weight(1f)) {
            when {
                route != null -> Text(
                    text = formatWalkingSummary(route.durationSeconds, route.distanceMeters),
                    fontSize = 26.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = colors.onSurface,
                )

                loading -> Row(verticalAlignment = Alignment.CenterVertically) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(20.dp),
                        strokeWidth = 2.dp,
                        color = colors.primary,
                    )
                    Spacer(Modifier.width(12.dp))
                    Text(
                        text = "Finding route…",
                        style = MaterialTheme.typography.titleMedium,
                        color = colors.onSurface,
                    )
                }

                failed -> Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(
                        text = "Couldn't get walking route",
                        style = MaterialTheme.typography.titleMedium,
                        color = colors.onSurface,
                    )
                    TextButton(
                        onClick = onOpenInMaps,
                        contentPadding = androidx.compose.foundation.layout.PaddingValues(0.dp),
                    ) {
                        Text("Open in Google Maps", color = colors.primary)
                    }
                }
            }
        }
        Spacer(Modifier.width(12.dp))
        CloseCircleButton(onClick = onClose)
    }
}

@Composable
private fun CloseCircleButton(onClick: () -> Unit) {
    val colors = MaterialTheme.colorScheme
    val iconColor = colors.onSurfaceVariant
    Box(
        modifier = Modifier
            .size(40.dp)
            .clip(CircleShape)
            .background(colors.surfaceVariant)
            .clickable(role = Role.Button, onClick = onClick)
            .semantics { contentDescription = "Close directions" },
        contentAlignment = Alignment.Center,
    ) {
        // drawn X so we don't depend on material-icons
        Canvas(modifier = Modifier.size(14.dp)) {
            val stroke = 2.dp.toPx()
            drawLine(iconColor, Offset.Zero, Offset(size.width, size.height), stroke, StrokeCap.Round)
            drawLine(iconColor, Offset(size.width, 0f), Offset(0f, size.height), stroke, StrokeCap.Round)
        }
    }
}
