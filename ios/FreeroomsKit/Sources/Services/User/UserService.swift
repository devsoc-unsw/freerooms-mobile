//
//  UserService.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 1/1/2027.
//

public import FreeroomsModels

// MARK: - UserService

/// A service that provides and operations dealing with users preferences
public protocol UserService: AnyObject, Sendable {
  
  // MARK: Favorites
  
  #warning("TODO: Notify observers if a favorite status changes")
  
  /// Checks if the requested room is favorited
  func isRoomFavorited(id: Room.ID) async throws -> Bool
  
  /// Sets the favorite status for a room
  func setRoomFavorited(id: Room.ID, isFavorited: Bool) async throws
  
  /// Gets all registered favorites
  func getAllFavorites() async throws -> [Room.ID]
}

// MARK: - InMemoryUserService

/// A ``UserService`` that keeps preferences in memory
///
/// This may be useful for testing
public final actor InMemoryUserService: UserService {
  private var _favorites = Set<Room.ID>()
  
  public func isRoomFavorited(id: Room.ID) async throws -> Bool {
    _favorites.contains(id)
  }
  
  public func setRoomFavorited(id: Room.ID, isFavorited: Bool) async throws {
    _favorites.insert(id)
  }
  
  public func getAllFavorites() async throws -> [Room.ID] {
    Array(_favorites)
  }
  
}
