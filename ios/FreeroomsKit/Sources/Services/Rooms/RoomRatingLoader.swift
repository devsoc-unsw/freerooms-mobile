//
//  RoomRatingLoader.swift
//  Rooms
//
//  Created by Dicko Evaldo on 17/3/2026.
//

public import FreeroomsModels
public import Foundation
import VISOR
import VISORTestDoubles

public protocol RoomRatingLoader: AnyObject, Sendable {
  
  /// Fetches room ratings for a provided room from the server
  ///
  /// - Parameters:
  ///   - roomID: The id for the room
  ///
  /// - Throws:
  ///   ``HTTPSessionError`` when an error occurs while fetching from the server
  func fetchRoomRating(roomID: Room.ID) async throws -> RoomRating
}

public final class LiveRoomRatingLoader: RoomRatingLoader {
  private let ratingBaseURL: URL
  private let session: any HTTPSession
  
  public init(session: any HTTPSession, ratingBaseURL: URL) {
    self.session = session
    self.ratingBaseURL = ratingBaseURL
  }
  
  public convenience init(session: any HTTPSession, baseURL: URL, ratingEndpointPath: String = "rating") {
    self.init(session: session, ratingBaseURL: baseURL.appending(path: ratingEndpointPath))
  }
  
  public func fetchRoomRating(roomID: Room.ID) async throws -> RoomRating {
    let ratingURL = ratingBaseURL.appending(component: roomID)
    return try await session.decodableJSONData(from: ratingURL, as: RoomRating.self)
  }
  
}
