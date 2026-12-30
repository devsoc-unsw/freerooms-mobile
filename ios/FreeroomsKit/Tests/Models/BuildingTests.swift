//
//  BuildingTests.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 29/12/2026.
//

import Testing
import FreeroomsModels

@Suite("Building")
struct BuildingTests {
  
  #if FREEROOMS_INCLUDE_PREVIEW_DATA
  @Test("Can convert valid Room ID to Building ID", arguments: Room.previewData.map { ($0.id, $0.buildingId) })
  func test_canConvertValidRoomIdToBuildingId(_ roomId: Room.ID, _ buildingId: Building.ID) throws {
    let result = try #require(Building.id(from: roomId))
    #expect(result == buildingId)
  }
  #endif
  
  @Test("Fails to convert invalid Room ID to BuildingID ", arguments: [
    "INVALID",
  ])
  func test_failsToConvertInvalidRoomIdToBuildingId(_ roomId: Room.ID) {
    #expect(Building.id(from: roomId) == nil)
  }
  
}
