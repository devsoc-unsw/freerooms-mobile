package com.devsoc.freerooms.feature.map.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.DirectionsWalk
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.devsoc.freerooms.core.ui.FreeroomsTheme
import com.devsoc.freerooms.core.ui.RoomListRowSkeleton
import com.devsoc.freerooms.core.ui.SectionSkeleton
import com.devsoc.freerooms.core.ui.sectionCardItems
import com.devsoc.freerooms.feature.buildings.data.Building
import com.devsoc.freerooms.feature.buildings.ui.buildingFullImageResId
import com.devsoc.freerooms.feature.rooms.data.Room
import com.devsoc.freerooms.feature.rooms.ui.RoomCard

/** Grabber shown at the top of the map bottom sheet. */
@Composable
fun MapSheetDragHandle(modifier: Modifier = Modifier) {
    Box(
        modifier = modifier
            .padding(vertical = 10.dp)
            .size(width = 36.dp, height = 5.dp)
            .background(MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.5f), CircleShape),
    )
}

@Composable
fun BuildingMapSheetContent(
    building: Building,
    rooms: List<Room>,
    roomsLoading: Boolean,
    onClose: () -> Unit,
    onGetDirections: () -> Unit,
    onRoomClick: (Room) -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = MaterialTheme.colorScheme
    val availableCount = building.numberOfAvailableRooms ?: 0

    LazyColumn(
        modifier = modifier,
        contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 120.dp),
    ) {
        item(key = "header") {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = building.name,
                        fontSize = 28.sp,
                        fontWeight = FontWeight.Medium,
                        color = colors.onSurface,
                    )
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(
                            text = if (availableCount == 1) {
                                "1 room available"
                            } else {
                                "$availableCount rooms available"
                            },
                            fontSize = 15.sp,
                            color = colors.onSurfaceVariant,
                        )
                        Spacer(Modifier.width(8.dp))
                        Box(
                            modifier = Modifier
                                .size(12.dp)
                                .background(
                                    capacityColour(building.numberOfAvailableRooms),
                                    CircleShape,
                                ),
                        )
                    }
                }
                Spacer(Modifier.width(12.dp))
                Box(
                    modifier = Modifier
                        .size(36.dp)
                        .clip(CircleShape)
                        .background(colors.surfaceVariant)
                        .clickable(onClick = onClose),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = Icons.Filled.Close,
                        contentDescription = "Close",
                        modifier = Modifier.size(18.dp),
                        tint = colors.onSurfaceVariant,
                    )
                }
            }
        }

        item(key = "image") {
            val imageModifier = Modifier
                .padding(top = 16.dp)
                .fillMaxWidth()
                .aspectRatio(2.4f)
                .clip(RoundedCornerShape(12.dp))
            val resId = buildingFullImageResId(building.id)
            if (resId != null) {
                Image(
                    painter = painterResource(resId),
                    contentDescription = building.name,
                    modifier = imageModifier,
                    contentScale = ContentScale.Crop,
                )
            } else {
                Box(modifier = imageModifier.background(colors.surfaceVariant))
            }
        }

        item(key = "directions") {
            Row(
                modifier = Modifier
                    .padding(top = 16.dp)
                    .fillMaxWidth()
                    .height(48.dp)
                    .clip(CircleShape)
                    .background(colors.primary)
                    .clickable(onClick = onGetDirections),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.DirectionsWalk,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp),
                    tint = colors.onPrimary,
                )
                Spacer(Modifier.width(8.dp))
                Text(
                    text = "Get Directions",
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Medium,
                    color = colors.onPrimary,
                )
            }
        }

        if (roomsLoading && rooms.isEmpty()) {
            item(key = "rooms-skeleton") {
                SectionSkeleton(
                    title = "Rooms",
                    rowCount = 5,
                    topPadding = 16.dp,
                ) {
                    RoomListRowSkeleton()
                }
            }
        } else if (rooms.isEmpty()) {
            item(key = "rooms-empty") {
                Text(
                    text = "No rooms found",
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(20.dp),
                    style = MaterialTheme.typography.bodyMedium,
                    color = colors.onSurface,
                )
            }
        } else {
            item(key = "rooms-spacer") { Spacer(Modifier.height(16.dp)) }
            sectionCardItems(
                items = rooms,
                key = Room::id,
            ) { room ->
                RoomCard(
                    room = room,
                    onClick = { onRoomClick(room) },
                )
            }
        }
    }
}

@Preview(showBackground = true)
@Composable
private fun BuildingMapSheetContentPreview() {
    FreeroomsTheme(darkTheme = true) {
        BuildingMapSheetContent(
            building = Building(
                id = "K-K15",
                name = "Old Main Building",
                lat = 0.0,
                long = 0.0,
                numberOfAvailableRooms = 5,
            ),
            rooms = emptyList(),
            roomsLoading = true,
            onClose = {},
            onGetDirections = {},
            onRoomClick = {},
        )
    }
}
