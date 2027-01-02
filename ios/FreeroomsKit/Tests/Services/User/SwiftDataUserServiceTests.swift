//
//  SwiftDataUserServiceTests.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 1/1/2027.
//

import Testing
import FreeroomsModels
@testable import FreeroomsServices
import SwiftData

extension UserTests {
  
  @Suite("SwiftDataUserService")
  struct SwiftDataUserServiceTests {
    let sut: SwiftDataUserService
    
    static func makeTestModelContainer() throws -> ModelContainer {
      let schema              = Schema(SwiftDataUserService.persistentModels)
      let modelConfiguration  = ModelConfiguration(isStoredInMemoryOnly: true)
      let modelContainer      = try ModelContainer(for: schema, configurations: modelConfiguration)
      return modelContainer
    }
    
    private static var allRoomIdsIfAvailable: [Room.ID]? {
      #if FREEROOMS_INCLUDE_PREVIEW_DATA
      return Room.previewData.map(\.id)
      #else
      return nil
      #endif
    }
    
    init() throws {
      let modelContainer = try Self.makeTestModelContainer()
      self.sut = SwiftDataUserService(modelContainer: modelContainer)
    }
    
    @Test("No favorites on creation")
    func test_noFavoritesOnCreation() async throws {
      let favorites = try await sut.getAllFavorites()
      #expect(favorites.isEmpty)
    }
    
    @Test("Can save and load favorites", arguments: [
      ["K-G6-G13"],
      ["K-B16-LG03", "K-C20-103", "K-C27-120", "K-C27-122", "K-C27-123", "K-E10-125", "K-E4-211", "K-H13-2001", "K-H13-2061", "K-H13-M032"],
      allRoomIdsIfAvailable,
    ].compactMap(\.self))
    func test_saveAndLoadFavorites(_ expectedFavorites: [Room.ID]) async throws {
      
      // Add favorites first
      try await withThrowingDiscardingTaskGroup { group in
        for id in expectedFavorites {
          group.addTask {
            try await sut.setRoomFavorited(id: id, isFavorited: true)
          }
        }
      }
      
      // Check if the list of favorites are what we expect
      // - Order doesn't matter here, as we used a task group to add favorites
      try await #expect(Set(sut.getAllFavorites()) == Set(expectedFavorites))
      
      // Check if each room was favorited, again concurrently
      try await withThrowingDiscardingTaskGroup { group in
        for id in expectedFavorites {
          group.addTask {
            try await #expect(sut.isRoomFavorited(id: id))
          }
        }
      }
      
      // Remove all favorited rooms individually
      try await withThrowingDiscardingTaskGroup { group in
        for id in expectedFavorites {
          group.addTask {
            try await sut.setRoomFavorited(id: id, isFavorited: false)
          }
        }
      }
      
      // Check if each room was not favorited, again concurrently
      try await withThrowingDiscardingTaskGroup { group in
        for id in expectedFavorites {
          group.addTask {
            try await #expect(!sut.isRoomFavorited(id: id))
          }
        }
      }
      
      // Check if the list of favorites are empty
      let finalFavorites = try await sut.getAllFavorites()
      #expect(finalFavorites.isEmpty)
    }
    
  }
  
}
