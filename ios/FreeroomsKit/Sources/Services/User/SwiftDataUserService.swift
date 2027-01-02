//
//  SwiftDataUserService.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 1/1/2027.
//

public import FreeroomsModels
public import SwiftData
import Foundation

public final actor SwiftDataUserService: UserService {
  nonisolated private let modelContainer: ModelContainer
  private let modelContext: ModelContext
  
  /// Create a user service from the provided model container
  ///
  /// - Precondition:
  ///   The provided `modelContainer` must have ``SwiftDataUserService/persistentModels`` registered.
  public init(modelContainer: ModelContainer) {
    let modelContext = ModelContext(modelContainer)
    modelContext.autosaveEnabled = true
    
    self.modelContainer = modelContainer
    self.modelContext = modelContext
  }
  
  // MARK: Favorite
  
  public func isRoomFavorited(id: Room.ID) async throws -> Bool {
    var request = FetchDescriptor<RoomFavorite>()
    request.predicate = #Predicate { $0.roomId == id }
    let count = try modelContext.fetchCount(request)
    assert((0...1).contains(count), "Favorites must all have a unique roomID")
    return count == 1
  }
  
  public func setRoomFavorited(id: Room.ID, isFavorited: Bool) async throws {
    try modelContext.transaction {
      if isFavorited {
        // Add the new favorite, providing the new timestamp
        let favorite = RoomFavorite(roomID: id, timestamp: .now)
        modelContext.insert(favorite)
      } else {
        // Request for the model to be removed, if it exists
        try modelContext.delete(
          model: RoomFavorite.self,
          where: #Predicate<RoomFavorite> {
            $0.roomId == id
          })
      }
    }
  }
  
  public func getAllFavorites() async throws -> [Room.ID] {
    var request = FetchDescriptor<RoomFavorite>()
    request.sortBy = [ SortDescriptor(\.timestamp, order: .reverse) ]
    let favorites = try modelContext.fetch(request)
    return favorites.map(\.roomId)
  }
  
}

// MARK: - Swift Data Models

extension SwiftDataUserService {
  
  /// The `SwiftData::PersistentModel`s required for this service to function
  internal static var persistentModels: [any PersistentModel.Type] {
    [
      RoomFavorite.self,
    ]
  }
  
  @Model
  internal final class RoomFavorite {
    @Attribute(.unique)
    var roomId: Room.ID
    var timestamp: Date
    
    init(roomID: Room.ID, timestamp: Date) {
      self.roomId = roomID
      self.timestamp = timestamp
    }
  }
  
}
