//
//  LiveRoomLoader.swift
//  Rooms
//
//  Created by Muqueet Mohsen Chowdhury on 6/8/2025.
//

public import Apollo
import DevSocAPI
import VISOR
public import VISORTestDoubles
public import FreeroomsModels
import Foundation

// MARK: - RoomLoaderError

public enum RoomLoaderError: Error {
  case connectivity
  case noDataAvailable
  case malformedJSON, fileNotFound
  case persistenceError
  case alreadySeeded
}

// MARK: - RoomLoader

@GenerateStub
public protocol RoomLoader: AnyObject {
  func fetch(buildingId: String) async -> Result<[Room], RoomLoaderError>
  func fetch() async -> Result<[Room], RoomLoaderError>
}

// MARK: - LiveGraphQLRoomLoader

public final actor LiveGraphQLRoomLoader: RoomLoader {

  // MARK: Lifecycle

  public init(
    client: ApolloClient,
    roomStatusLoader: (any RoomStatusLoader)?)
  {
    self.client = client
    self.roomStatusLoader = roomStatusLoader
  }

  // MARK: Public

  public let client: ApolloClient
  public let roomStatusLoader: (any RoomStatusLoader)?

  public func fetch() async -> Result<[Room], RoomLoaderError> {
    // Currently no caching is performed
    let query = AllRoomsQuery()
    do {
      let result = try await client.fetch(query: query)
      guard let data = result.data else {
        return .failure(.noDataAvailable)
      }
      // Convert the rooms
      var rooms = data.rooms.compactMap(Room.init(from:))
      await _combineRoomStatuses(into: &rooms)
      return .success(rooms)
    } catch {
      return .failure(.connectivity)
    }
  }

  public func fetch(buildingId: String) async -> Result<[Room], RoomLoaderError> {
    let query = BuildingRoomsQuery(buildingId: buildingId)
    do {
      let result = try await client.fetch(query: query)
      guard let data = result.data else {
        return .failure(.noDataAvailable)
      }
      // Convert the rooms
      var rooms = data.rooms.compactMap(Room.init(from:))
      await _combineRoomStatuses(into: &rooms, buildingId: buildingId)
      return .success(rooms)
    } catch {
      return .failure(.connectivity)
    }
  }

  // MARK: Private

  private func _combineRoomStatuses(into rooms: inout [Room], buildingId: Building.ID? = nil) async {
    guard let roomStatusLoader else { return }

    #warning("TODO: Don't fetch room statuses for unrelated buildings")
    #warning("TODO: Decide how to handle errors here")
    guard let roomStatuses = try? await roomStatusLoader.fetchRoomStatus() else { return }

    // Tuples are not Hashable yet, even if members are Hashable
    struct RoomKey: Hashable {
      let buildingId: String
      let roomId: String
    }
    let collected = [RoomKey: RoomStatus](uniqueKeysWithValues: roomStatuses.flatMap { buildingId, buildingRoomStatus in
      buildingRoomStatus.roomStatuses.map { roomId, roomStatus in
        (RoomKey(buildingId: buildingId, roomId: roomId), roomStatus)
      }
    })

    let dateFormatStyle = Date.ISO8601FormatStyle()
    for i in rooms.indices {
      guard let roomStatus = collected[RoomKey(buildingId: rooms[i].buildingId, roomId: rooms[i].roomNumber)] else { continue }
      rooms[i].status = roomStatus.availability
      rooms[i].endTime = try? dateFormatStyle.parse(roomStatus.endtime)
    }
  }

}

// MARK: - GraphQLRoomProtocol

internal protocol GraphQLRoomProtocol {
  var abbr: String { get }
  var accessibility: [String] { get }
  var audiovisual: [String] { get }
  var buildingId: String { get }
  var capacity: Int { get }
  var floor: String? { get }
  var id: String { get }
  var infotechnology: [String] { get }
  var lat: String { get }
  var long: String { get }
  var microphone: [String] { get }
  var name: String { get }
  var school: String { get }
  var seating: String? { get }
  var usage: String { get }
  var service: [String] { get }
  var writingMedia: [String] { get }
}

extension Room {

  internal init?(from graphQLRoom: some GraphQLRoomProtocol) {
    guard
      let lat = Double(graphQLRoom.lat),
      let long = Double(graphQLRoom.long)
    else {
      return nil
    }

    self.init(
      abbreviation: graphQLRoom.abbr,
      accessibility: graphQLRoom.accessibility,
      audioVisual: graphQLRoom.audiovisual,
      buildingId: graphQLRoom.buildingId,
      capacity: graphQLRoom.capacity,
      floor: graphQLRoom.floor,
      id: graphQLRoom.id,
      infoTechnology: graphQLRoom.infotechnology,
      latitude: lat,
      longitude: long,
      microphone: graphQLRoom.microphone,
      name: graphQLRoom.name,
      school: graphQLRoom.school,
      seating: graphQLRoom.seating,
      usage: graphQLRoom.usage,
      service: graphQLRoom.service,
      writingMedia: graphQLRoom.writingMedia,
      endTime: nil,
      overallRating: nil)
  }

}

// MARK: - DevSocAPI.AllRoomsQuery.Data.Room + GraphQLRoomProtocol

nonisolated extension DevSocAPI.AllRoomsQuery.Data.Room: GraphQLRoomProtocol { }

// MARK: - DevSocAPI.BuildingRoomsQuery.Data.Room + GraphQLRoomProtocol

nonisolated extension DevSocAPI.BuildingRoomsQuery.Data.Room: GraphQLRoomProtocol { }
