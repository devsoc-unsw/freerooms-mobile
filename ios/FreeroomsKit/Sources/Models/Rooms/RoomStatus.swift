//
//  RoomStatus.swift
//  Rooms
//
//  Created by Muqueet Mohsen Chowdhury on 2/9/2025.
//

import Foundation

// MARK: - RoomStatus

/// Represents the status of an individual room
public nonisolated struct RoomStatus: Codable, Equatable, Sendable {
  public let status: String
  public let endtime: String

  public init(status: String, endtime: String) {
    self.status = status
    self.endtime = endtime
  }

  public var availability: RoomAvailability {
    switch status {
    case "free": .available
    case "soon": .availableSoon
    case "busy": .unavailable
    default: .unknown
    }
  }
}

// MARK: - BuildingRoomStatus

/// Represents room status data for a specific building
public nonisolated struct BuildingRoomStatus: Codable, Equatable, Sendable {
  public let numAvailable: Int
  public let roomStatuses: [Room.ID: RoomStatus]

  public init(numAvailable: Int, roomStatuses: [Room.ID: RoomStatus]) {
    self.numAvailable = numAvailable
    self.roomStatuses = roomStatuses
  }
}
