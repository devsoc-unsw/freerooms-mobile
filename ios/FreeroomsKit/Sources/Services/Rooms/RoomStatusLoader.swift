//
//  RoomStatusLoader.swift
//  Rooms
//
//  Created by Muqueet Mohsen Chowdhury on 2/9/2025.
//

public import Foundation
import VISOR
import VISORTestDoubles
public import FreeroomsModels

// MARK: - RoomStatusLoader

@GenerateStub(.sendable)
public protocol RoomStatusLoader: Sendable {
  func fetchRoomStatus() async throws -> [Building.ID : BuildingRoomStatus]
}

// MARK: - LiveRoomStatusLoader

public final class LiveRoomStatusLoader: RoomStatusLoader, Sendable {

  // MARK: Lifecycle
  
  public init(session: any HTTPSession, statusURL: URL) {
    self.session = session
    self.statusURL = statusURL
  }

  public convenience init(session: any HTTPSession, baseURL: URL, statusEndpointPath: String = "/api/rooms/status") {
    self.init(session: session, statusURL: baseURL.appending(path: statusEndpointPath))
  }

  // MARK: Public
  
  public func fetchRoomStatus() async throws -> [Building.ID : BuildingRoomStatus] {
    try await session.decodableJSONData(from: statusURL, as: [Building.ID : BuildingRoomStatus].self)
  }

  // MARK: Private

  private let session: any HTTPSession
  private let statusURL: URL
}
