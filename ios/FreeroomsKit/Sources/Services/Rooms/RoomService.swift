//
//  RoomService.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 9/12/2026.
//

import VISOR
public import FreeroomsModels
public import VISORObservation
import VISORTestDoubles
import OSLog

// MARK: - RoomServiceProtocol

/// Provies information about `Rooms`s
///
/// This service provides an observable ``allRoomsSource``, allowing show rooms to update automatically
/// even if an update or refresh was triggered somewhere else in the application.
public protocol RoomServiceProtocol: AnyObject, Sendable {
  
  /// An `ObservationSource` that provides updates on when the list of rooms changes
  ///
  /// `ObservationSource` conforms to `AsyncSequence`, but `ViewModel`s can also bind
  /// to it to update UI.
  ///
  /// To potentially update this value, call ``fetchAllRooms()``. This value starts as `nil`.
  var allRoomsSource: ObservationSource<Result<[Room], any Error>?> { get }
  
  /// Whether the service has **successfully** fetched **all** rooms on the last fetch
  ///
  /// - Important:
  ///   If a fetch fails to complete, the value must be set back to `false`
  ///
  /// This can be checked to prevent unnecessary fetches
  var hasFetchedAllRooms: Bool { get async }
  
  /// Fetches the latest status of rooms
  ///
  /// The results can be discarded, as the update can also be observed through ``allRoomsSource``.
  /// When an error occurs, a `nil` update to ``allRoomsSource`` will be published.
  @discardableResult
  func fetchAllRooms() async throws -> [Room]
  
  /// Fetches **all** rooms if they haven't already been fetched
  ///
  /// - Returns:
  ///   An array of `Room`s, or `nil` if no fetch was required
  @discardableResult
  func fetchAllRoomsIfNeeded() async throws -> [Room]?
  
  /// Fetches all the rooms matching the provided `buildingId`
  ///
  /// - Parameters:
  ///   - buildingId: The rooms to fetch that match the provided building`id`.
  func fetchRooms(inBuildingWithId buildingId: Building.ID) async throws -> [Room]
  
  
  func fetchBookings(forRoomWithId roomId: Room.ID) async throws -> [RoomBooking]
  
  #warning("TODO: Add individual room fetching")
}

extension RoomServiceProtocol {
  
  public func fetchAllRoomsIfNeeded() async throws -> [Room]? {
    guard await !hasFetchedAllRooms else { return nil }
    return try await fetchAllRooms()
  }
  
}

// MARK: - RoomService

public final actor RoomService: RoomServiceProtocol {
  private nonisolated let allRoomsChannel = ObservationChannel<Result<[Room], any Error>?>(nil)
  private let roomLoader: any RoomLoader
  private let roomBookingLoader: any RoomBookingLoader

  nonisolated private let logger = Logger(
    subsystem: "app.devsoc.FreeroomsKit.Services",
    category: "RoomService")
  
  public init(
    roomLoader: any RoomLoader,
    roomBookingLoader: any RoomBookingLoader)
  {
    self.roomLoader = roomLoader
    self.roomBookingLoader = roomBookingLoader
  }
  
  public nonisolated var allRoomsSource: ObservationSource<Result<[Room], any Error>?> {
    allRoomsChannel.source
  }
  
  public var hasFetchedAllRooms: Bool = false
  
  @discardableResult
  public func fetchAllRooms() async throws -> [Room] {
    do {
      let rooms = try await roomLoader.fetch().get()
      logger.trace("Fetched all \(rooms.count) rooms")
      allRoomsChannel.publish(.success(rooms))
      hasFetchedAllRooms = true
      return rooms
    } catch {
      logger.error("Failed to fetch all rooms: \(error)")
      allRoomsChannel.publish(.failure(error))
      hasFetchedAllRooms = false
      throw error
    }
  }

  public func fetchRooms(inBuildingWithId buildingId: Building.ID) async throws -> [Room] {
    do {
      let rooms = try await roomLoader.fetch(buildingId: buildingId).get()
      logger.trace("Fetched \(rooms.count) rooms with building id \(buildingId)")
      return rooms
    } catch {
      logger.error("Failed to fetch rooms with building id \(buildingId): \(error)")
      throw error
    }
  }
  
  public func fetchBookings(forRoomWithId roomId: Room.ID) async throws -> [RoomBooking] {
    do {
      let bookings = try await roomBookingLoader.fetch(bookingsOf: roomId, allowingCache: true)
      logger.trace("Fetched \(bookings.count) bookings with room id \(roomId)")
      return bookings
    } catch {
      logger.error("Failed to fetch room bookings with room id \(roomId): \(error)")
      throw error
    }
  }

}

// MARK: FixedRoomsService

/// A ``RoomServiceProtocol`` that always returns the same rooms
///
/// This is useful for testing or previews
public final actor FixedRoomService: RoomServiceProtocol {
  private nonisolated let allRoomsChannel = ObservationChannel<Result<[Room], any Error>?>(nil)
  private let rooms: [Room]
  private let delay: Duration?
  
  public nonisolated var allRoomsSource: ObservationSource<Result<[Room], any Error>?> {
    allRoomsChannel.source
  }
  
  public var hasFetchedAllRooms: Bool = false
  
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
    if let delay { try await Task.sleep(for: delay) }
    allRoomsChannel.publish(.success(rooms))
    hasFetchedAllRooms = true
    return rooms
  }

  public func fetchRooms(inBuildingWithId buildingId: Building.ID) async throws -> [Room] {
    if let delay { try await Task.sleep(for: delay) }
    return rooms.filter { $0.buildingId == buildingId }
  }
  
  public func fetchBookings(forRoomWithId roomId: Room.ID) async throws -> [RoomBooking] {
    #warning("TODO: Add preview room bookings")
    return []
  }
}
