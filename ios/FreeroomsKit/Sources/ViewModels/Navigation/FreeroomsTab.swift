//
//  FreeroomsTab.swift
//  CommonUI
//
//  Created by Matthew Yuen on 28/8/2026.
//

public import VISOR

// MARK: - FreeroomsTab

public nonisolated enum FreeroomsTab: String, CaseIterable, RootDestination {
  case buildings = "Buildings"
  case map = "Map"
  case rooms = "Rooms"
  case bookings = "Bookings"
}
