package com.devsoc.freerooms.feature.map.data

import com.mapbox.geojson.Point

data class LatLng(val latitude: Double, val longitude: Double)

fun LatLng.toPoint(): Point = Point.fromLngLat(longitude, latitude)

fun Point.toLatLng(): LatLng = LatLng(latitude(), longitude())
