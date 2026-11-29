package com.devsoc.freerooms.feature.map.data

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import com.mapbox.common.MapboxOptions

private const val TAG = "MapboxToken"
private const val TOKEN_META_DATA = "com.mapbox.token"

// Value of MAPBOX_ACCESS_TOKEN in local.defaults.properties when no real token is configured
private const val UNSET_TOKEN = "MAPBOX_TOKEN_NOT_SET"

// The secrets plugin injects MAPBOX_ACCESS_TOKEN (from local.properties) into the app manifest
fun mapboxAccessToken(context: Context): String? = try {
    val pm = context.packageManager
    val info = if (Build.VERSION.SDK_INT >= 33) {
        pm.getApplicationInfo(
            context.packageName,
            PackageManager.ApplicationInfoFlags.of(PackageManager.GET_META_DATA.toLong()),
        )
    } else {
        @Suppress("DEPRECATION")
        pm.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
    }
    info.metaData?.getString(TOKEN_META_DATA)?.takeIf { it.isNotBlank() && it != UNSET_TOKEN }
} catch (e: Exception) {
    Log.w(TAG, "Could not read Mapbox access token from manifest", e)
    null
}

// Must run before the first MapView is created
fun installMapboxAccessToken(token: String) {
    if (MapboxOptions.accessToken != token) MapboxOptions.accessToken = token
}
