//
//  RoomService.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 9/12/2026.
//

import VISOR
public import Foundation
public import FreeroomsModels
import VISORObservation
import VISORTestDoubles
import OSLog

// MARK: - RoomServiceProtocol

/// Provies information about `Rooms`s
///
/// This service provides an observable ``allRoomsSource``, allowing show rooms to update automatically
/// even if an update or refresh was triggered somewhere else in the application.
public protocol RoomServiceProtocol: AnyObject, Sendable {
  
  /// Fetches the latest status of rooms
  ///
  /// The results can be discarded, as the update can also be observed through ``allRoomsSource``.
  /// When an error occurs, a `nil` update to ``allRoomsSource`` will be published.
  ///
  /// - Important:
  ///   The order of the returned rooms is not guaranteed.
  func fetchAllRooms() async throws -> [Room]
  
  /// Fetches all the rooms matching the provided `buildingId`
  ///
  /// - Parameters:
  ///   - buildingId: The rooms to fetch that match the provided building`id`.
  func fetchRooms(inBuildingWithId buildingId: Building.ID) async throws -> [Room]
  
  /// Fetches information about the room
  ///
  /// - Parameters:
  ///   - roomId: The room id to search for
  ///
  /// - Returns:
  ///   The `Room` matching the provided id
  ///
  /// - Throws:
  ///   ``RoomServiceError/roomNotFound(id:)`` if a room with the provided id does not exist
  ///   or the `roomId` is invalid.
  func fetchRoom(with roomId: Room.ID) async throws -> Room
  
  /// Fetches bookings matching the provided room id
  ///
  /// - Parameters:
  ///   - roomId: The room id to fetch bookings for
  func fetchBookings(forRoomWithId roomId: Room.ID) async throws -> [RoomBooking]
  
  /// Fetches ratings matching the provided room id
  ///
  /// - Parameters:
  ///   - roomId: The room id to fetch ratings for
  func fetchRoomRating(forRoomWithId roomId: Room.ID) async throws -> RoomRating
}

// MARK: - RoomService

public final actor RoomService: RoomServiceProtocol {
  private let roomLoader: any RoomLoader
  private let roomBookingLoader: any RoomBookingLoader
  private let roomRatingLoader: any RoomRatingLoader
  
  // TODO: Profile and decide if this is the ideal cache structure
  private var rooms: [Room.ID : Room] = [:]
  private var cacheState: CacheState = .none
  
  private var roomRatings: [Room.ID : RoomRating] = [:]
  
  private enum CacheState: Equatable {
    case none
    case certainBuildings(Set<Building.ID>)
    case all
    
    var fullyPopulated: Bool {
      self == .all
    }
    
    func requiresFetching(for buildingId: Building.ID) -> Bool {
      switch self {
      case .all:
        false
      case .certainBuildings(let buildings):
        !buildings.contains(buildingId)
      case .none:
        true
      }
    }
    
    mutating func registerUpdate(for buildingId: Building.ID) {
      switch self {
      case .all:
        break
      case .certainBuildings(var buildings):
        if buildings.insert(buildingId).inserted {
          self = .certainBuildings(buildings)
        }
      case .none:
        self = .certainBuildings([buildingId])
      }
    }
    
  }

  nonisolated private let logger = Logger(
    subsystem: "app.devsoc.FreeroomsKit.Services",
    category: "RoomService")
  
  public init(
    roomLoader: any RoomLoader,
    roomBookingLoader: any RoomBookingLoader,
    roomRatingLoader: any RoomRatingLoader)
  {
    self.roomLoader = roomLoader
    self.roomBookingLoader = roomBookingLoader
    self.roomRatingLoader = roomRatingLoader
  }
  
  @discardableResult
  public func fetchAllRooms() async throws -> [Room] {
    // Check if we need to fetch rooms
    if !ServiceConfiguration.allowCache || !cacheState.fullyPopulated {
      logger.trace("Fetching all rooms...")
      let fetchedRooms = try await roomLoader.fetch().get()
      rooms.reserveCapacity(fetchedRooms.count)
      for room in fetchedRooms {
        rooms[room.id] = room
      }
      cacheState = .all
      logger.trace("Fetched \(fetchedRooms.count) rooms")
      return fetchedRooms
    } else {
      logger.trace("Using cached rooms")
      return rooms.values.map(\.self)
    }
  }

  public func fetchRooms(inBuildingWithId buildingId: Building.ID) async throws -> [Room] {
    if !ServiceConfiguration.allowCache || cacheState.requiresFetching(for: buildingId) {
      logger.trace("Fetching rooms for building id \(buildingId)...")
      let fetchedRooms = try await roomLoader.fetch(buildingId: buildingId).get()
      for room in fetchedRooms {
        rooms[room.id] = room
      }
      cacheState.registerUpdate(for: buildingId)
      logger.trace("Fetched \(fetchedRooms.count) for building id \(buildingId)")
      return fetchedRooms
    } else {
      logger.trace("Using cached rooms for building id \(buildingId)")
      return rooms.values.filter { $0.buildingId == buildingId }
    }
  }
  
  public func fetchRoom(with roomId: Room.ID) async throws -> Room {
    guard let buildingId = Building.id(from: roomId) else {
      logger.trace("Failed to extract building id from room id \(roomId)")
      throw RoomServiceError.roomNotFound(id: roomId)
    }
    if !ServiceConfiguration.allowCache || cacheState.requiresFetching(for: buildingId) {
      logger.trace("Refetcing room with id \(roomId)")
      guard let room = try await fetchRooms(inBuildingWithId: buildingId).first(where: { $0.id == roomId }) else {
        throw RoomServiceError.roomNotFound(id: roomId)
      }
      return room
    } else {
      guard let room = rooms[roomId] else {
        logger.trace("Failed to find room with id \(roomId) in cache. This should only occur if the room does not exist.")
        throw RoomServiceError.roomNotFound(id: roomId)
      }
      logger.trace("Using cached room with id \(roomId)")
      return room
    }
  }
  
  public func fetchBookings(forRoomWithId roomId: Room.ID) async throws -> [RoomBooking] {
    do {
      let bookings = try await roomBookingLoader.fetch(bookingsOf: roomId)
      logger.trace("Fetched \(bookings.count) bookings with room id \(roomId)")
      return bookings
    } catch {
      logger.error("Failed to fetch room bookings with room id \(roomId): \(error)")
      throw error
    }
  }
  
  public func fetchRoomRating(forRoomWithId roomId: Room.ID) async throws -> RoomRating {
    do {
      if ServiceConfiguration.allowCache, let cachedRating = roomRatings[roomId] {
        logger.trace("Using cached rating for room with id \(roomId)")
        return cachedRating
      }
      logger.trace("Refetching rating with room id \(roomId)")
      let ratings = try await roomRatingLoader.fetchRoomRating(roomID: roomId)
      roomRatings[roomId] = ratings
      return ratings
    } catch {
      logger.error("Failed to fetch room rating with room id \(roomId): \(error)")
      throw error
    }
  }

}

// MARK: FixedRoomsService

/// A ``RoomServiceProtocol`` that always returns the same rooms
///
/// This is useful for testing or previews
public final actor FixedRoomService: RoomServiceProtocol {
  private let rooms: [Room]
  private let delay: Duration?
  
  /// Creates a new ``FixedRoomService`` with the specified buildings and delay
  ///
  /// - Parameters:
  ///   - rooms: The rooms to return
  ///   - delay: The time to wait before returning. Set to `nil` to not wait
  public init(
    rooms: [Room],
    delay: Duration? = .seconds(1))
  {
    self.rooms = rooms
    self.delay = delay
  }
  
  @discardableResult
  public func fetchAllRooms() async throws -> [Room] {
    try await waitForDelay()
    return rooms
  }

  public func fetchRooms(inBuildingWithId buildingId: Building.ID) async throws -> [Room] {
    try await waitForDelay()
    return rooms.filter { $0.buildingId == buildingId }
  }
  
  public func fetchRoom(with roomId: Room.ID) async throws -> Room {
    try await waitForDelay()
    guard let room = rooms.first(where: { $0.id == roomId }) else {
      throw RoomServiceError.roomNotFound(id: roomId)
    }
    return room
  }
  
  public func fetchBookings(forRoomWithId roomId: Room.ID) async throws -> [RoomBooking] {
    try await waitForDelay()
    #warning("TODO: Add preview room bookings")
    return []
  }
  
  public func fetchRoomRating(forRoomWithId roomId: Room.ID) async throws -> RoomRating {
    try await waitForDelay()
    #warning("TODO: Add preview room ratings")
    return RoomRating(
      roomId: roomId,
      overallRating: 4.0,
      averageRating: AverageRating(
        cleanliness: 3.5,
        location: 4.0,
        quietness: 4.5))
  }
  
  private func waitForDelay() async throws {
    if let delay { try await Task.sleep(for: delay) }
  }
  
}

// MARK: - RoomServiceError

public enum RoomServiceError: Error, LocalizedError {
  /// A room with the provided id was not found
  case roomNotFound(id: Room.ID)
  
  public var errorDescription: String? {
    switch self {
    case .roomNotFound(id: let id):
      "A room with the id \(id) was not found"
    }
  }
}
