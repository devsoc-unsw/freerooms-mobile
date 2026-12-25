//
//  RoomBookingLoader.swift
//  Rooms
//
//  Created by Chris Wong on 4/9/2025.
//

public import Foundation
public import FreeroomsModels
import FreeroomsCompatability
import VISOR
import VISORTestDoubles

// MARK: - RoomBookingLoaderError

/// Errors that can occur when loading room bookings
public enum RoomBookingLoaderError: Error, LocalizedError {
  /// The room id that was provided was invalid
  case invalidRoomID(Room.ID)
  /// Something went wrong when making the network request
  case connectivity(Room.ID, any Error)
  /// The server did not respond with a success response, or the response is invalid
  case invalidResponse(Room.ID, HTTPURLResponse)
  /// The server responded with invalid data
  case invalidData(Room.ID, any Error)
  
  public var errorDescription: String? {
    switch self {
    case .invalidRoomID(let roomID):
      "The room id \"\(roomID)\" is invalid"
    case .connectivity(let roomID, let error):
      "Failed to fetch room bookings for room \(roomID): \(error.localizedDescription)"
    case .invalidResponse(let roomID, let response):
      "Failed to fetch room bookings for room \(roomID): \(response.statusCode) \(HTTPURLResponse.localizedString(forStatusCode: response.statusCode))"
    case .invalidData(let roomID, let error):
      "Failed to decode room bookings for room \(roomID): \(error.localizedDescription)"
    }
  }
}

// MARK: - RemoteRoomBookingLoader

/// Loads room bookings from a data source
@GenerateStub(.sendable)
public protocol RoomBookingLoader: AnyObject, Sendable {
  /// Fetches the room bookings of a room
  ///
  /// Results can be cached by the loader to allow faster, but can become outdated.
  /// Prefer to use cached results whenever possible.
  ///
  /// - Parameters:
  ///   - roomID: The room id to search for bookings
  ///   - allowingCache: Whether to allow the use of cached results.
  ///     Set this to `false` when the user manually refreshes the content.
  func fetch(bookingsOf roomID: Room.ID, allowingCache: Bool) async throws -> [RoomBooking]
}

// MARK: - LiveRemoteRoomBookingLoader

public final class LiveRoomBookingLoader: RoomBookingLoader, Sendable {
  public typealias Error = RoomBookingLoaderError

  // MARK: Lifecycle
  
  public init(session: any HTTPSession, statusURL: URL) {
    #warning("TODO: Move this in a centralised place for all services")
    let timeZone    = TimeZone(identifier: "Australia/Sydney")!
    let formatStyle = Date.ISO8601FormatStyle(timeZone: timeZone)
    
    self.session      = session
    self.statusURL    = statusURL
    self.formatStyle  = formatStyle
    
    // The max amount of room bookings the cache should hold
    cache.countLimit = 100
  }
  
  public convenience init(session: any HTTPSession, baseURL: URL, statusEndpointPath: String = "/api/rooms/bookings/") {
    self.init(session: session, statusURL: baseURL.appending(path: statusEndpointPath))
  }

  // MARK: Public

  @concurrent
  public func fetch(
    bookingsOf roomID: String,
    allowingCache: Bool
  ) async throws -> [RoomBooking] {
    guard !roomID.isEmpty else {
      throw Error.invalidRoomID(roomID)
    }
    
    /// Check if we already have cached bookings
    if allowingCache, let bookings = checkCache(for: roomID) {
      return bookings
    }
    
    /// Fetch the data from the server
    let url = statusURL.appending(component: roomID)
    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await session.data(from: url)
    } catch {
      throw Error.connectivity(roomID, error)
    }
    
    /// Make sure we get a success response
    guard let response = response as? HTTPURLResponse else {
      preconditionFailure("Expected to receive a HTTPURLResponse instead of \(type(of: response as Any)).")
    }
    guard response.statusCode == 200 else {
      throw Error.invalidResponse(roomID, response)
    }
    
    /// Convert the fetched data into remote bookings with date strings
    let remoteBookings: [RemoteRoomBooking]
    do {
      remoteBookings = try JSONDecoder.freerooms.decode(RemoteRoomBookingResponse.self, from: data).bookings
    } catch {
      throw Error.invalidData(roomID, error)
    }
    
    /// Convert date strings into `Foundation.Date`
    let bookings = try remoteBookings.map {
      do {
        return RoomBooking(
          bookingType: $0.bookingType,
          end: try formatStyle.parse($0.end),
          name: $0.name,
          start: try formatStyle.parse($0.start)
        )
      } catch {
        throw Error.invalidData(roomID, error)
      }
    }
    
    /// Save bookings into the loader cache
    setCache(for: roomID, to: bookings)
    
    return bookings
  }

  // MARK: Private

  private let session: any HTTPSession
  private let statusURL: URL
  private let formatStyle: Date.ISO8601FormatStyle
  
  private func checkCache(for roomID: String) -> [RoomBooking]? {
    cache.object(forKey: roomID as NSString)?.value
  }
  
  private func setCache(for roomID: String, to bookings: [RoomBooking]) {
    cache.setObject(SharedBox(value: bookings), forKey: roomID as NSString)
  }
  
  // Both NSString and [RoomBooking] are Sendable
  @safe nonisolated(unsafe)
  private let cache = NSCache<NSString, SharedBox<[RoomBooking]>>()
}

// MARK: - RemoteRoomBooking

private struct RemoteRoomBooking: Sendable, Codable {
  let bookingType: String
  let end: String
  let name: String
  let start: String

  init(bookingType: String, end: String, name: String, start: String) {
    self.bookingType = bookingType
    self.end = end
    self.name = name
    self.start = start
  }
}

// MARK: - RemoteRoomBookingResponse

private struct RemoteRoomBookingResponse: Codable, Sendable {
  let id: String
  let name: String
  let bookings: [RemoteRoomBooking]

  init(id: String, name: String, bookings: [RemoteRoomBooking]) {
    self.id = id
    self.name = name
    self.bookings = bookings
  }
}
