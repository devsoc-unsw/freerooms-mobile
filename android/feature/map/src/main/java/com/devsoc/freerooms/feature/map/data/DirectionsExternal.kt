package com.devsoc.freerooms.feature.map.data

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri

// Fallback when the in-app route fails: hand off to Google Maps, or the browser if it isn't installed
fun openExternalWalkingDirections(context: Context, destination: LatLng) {
    val coords = "${destination.latitude},${destination.longitude}"
    val mapsIntent = Intent(Intent.ACTION_VIEW, Uri.parse("google.navigation:q=$coords&mode=w"))
        .setPackage("com.google.android.apps.maps")
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    val webIntent = Intent(
        Intent.ACTION_VIEW,
        Uri.parse("https://www.google.com/maps/dir/?api=1&destination=$coords&travelmode=walking"),
    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    try {
        context.startActivity(mapsIntent)
    } catch (_: ActivityNotFoundException) {
        try {
            context.startActivity(webIntent)
        } catch (_: ActivityNotFoundException) {
            // nothing can handle it
        }
    }
}
