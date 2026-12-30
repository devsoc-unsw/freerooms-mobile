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
  
  public convenience init(session: any HTTPSession, baseURL: URL, ratingEndpointPath: String = "/api/rating/") {
    self.init(session: session, ratingBaseURL: baseURL.appending(path: ratingEndpointPath))
  }
  
  public func fetchRoomRating(roomID: Room.ID) async throws -> RoomRating {
    let ratingURL = ratingBaseURL.appending(component: roomID)
    return try await session.decodableJSONData(from: ratingURL, as: RoomRating.self)
  }
  
}

/*

// MARK: - RoomRatingLoaderError

public enum RoomRatingLoaderError: Error, Equatable {
  case connectivity
  case invalidRoomID
  case invalidURL
}

// MARK: - RoomRatingLoader

@GenerateStub
public protocol RoomRatingLoader {
  func fetchRoomRating(roomID: String) async -> Result<RoomRating, RoomRatingLoaderError>
}

extension RoomRatingLoaderError {
  public var clientMessage: String {
    switch self {
    case .connectivity:
      "Failed to fetch room rating. Please check your internet connection."
    case .invalidRoomID:
      "Invalid room ID provided."
    case .invalidURL:
      "API URL doesn't exist."
    }
  }
}

// MARK: - LiveRoomRatingLoader

public struct LiveRoomRatingLoader: RoomRatingLoader {

  // MARK: Lifecycle

  public init(client: any HTTPClient, baseURL: URL, statusEndpointPath: String = "/api/rating/") {
    self.client = client
    self.baseURL = baseURL
    self.statusEndpointPath = statusEndpointPath
  }

  // MARK: Public

  public func fetchRoomRating(roomID: String) async -> Result<RoomRating, RoomRatingLoaderError> {
    guard !roomID.isEmpty else {
      return .failure(.invalidRoomID)
    }

    guard let url = URL(string: statusEndpointPath + roomID, relativeTo: baseURL) else {
      return .failure(.invalidURL)
    }

    let loader = NetworkCodableLoader<RoomRating>(client: client, url: url)

    switch await loader.fetch() {
    case .success(let response):
      return .success(response)
    case .failure:
      return .failure(.connectivity)
    }
  }

  // MARK: Private

  private let client: any HTTPClient
  private let baseURL: URL
  private let statusEndpointPath: String
}

*/
