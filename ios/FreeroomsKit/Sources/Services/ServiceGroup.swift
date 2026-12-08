//
//  ServiceGroup.swift
//  Freerooms
//
//  Created by Matthew Yuen on 28/11/2026.
//

import Apollo
import FreeroomsModels
public import Foundation

/// A group of dependencies and services for `ViewModel`s
///
/// This groups application services together for convenience.
/// Call ``production(using:)`` to create a ``ServiceGroup`` suitable for production use,
/// or call ``preview(emulating:)`` to create a group for development and testing.
///
/// - Important:
///   When adding new capabilities, only add outward facing services.
///   (Don't add implementation details such as loaders)
public final class ServiceGroup: Sendable {
  
  // Endpoints
  public let endpoints: FreeroomsEndpoints
  
  // Services
  public let buildingService: any BuildingServiceProtocol
  public let roomService: any RoomServiceProtocol
  
  public init(
    endpoints: FreeroomsEndpoints,
    buildingService: any BuildingServiceProtocol,
    roomService: any RoomServiceProtocol)
  {
    self.endpoints = endpoints
    self.buildingService = buildingService
    self.roomService = roomService
  }
  
  /// Create the default **live** service group
  ///
  /// This service group uses production services directly
  ///
  /// - Parameters:
  ///   - endpoints: The endpoints to use
  ///
  /// - Important:
  ///   Do not call this multiple times, keep the service group after creation.
  ///   Creating multiple ``ServiceGroup``s is expensive and may violate service invariants.
  public static func production(
    using endpoints: FreeroomsEndpoints = .production
  ) -> ServiceGroup {
    
    // Get the URLSession
    let httpSession = URLSession.freerooms
    
    // Create the Apollo Store with cache
    let apolloStore = ApolloStore(cache: InMemoryNormalizedCache())
    
    // Create the Apollo Client using the store
    let apolloClient = DevSoc.createLiveApolloClient(
      for: endpoints.hasuragres,
      using: apolloStore,
      urlSession: httpSession)
    
    // Room Status Loader
    let roomStatusLoader = LiveRoomStatusLoader(
      session: httpSession,
      baseURL: endpoints.backend)
    
    // Building Loader
    let buildingLoader = LiveGraphQLBuildingLoader(
      client: apolloClient,
      session: httpSession,
      baseURL: endpoints.backend,
      roomStatusLoader: roomStatusLoader,
      buildingsCache: nil)
    
    // Room Loader
    let roomLoader = LiveGraphQLRoomLoader(
      client: apolloClient,
      roomStatusLoader: roomStatusLoader)
    
    // Building Service
    let buildingService = BuildingService(
      buildingLoader: buildingLoader)
    
    // Room Service
    let roomService = RoomService(
      roomLoader: roomLoader)
    
    return ServiceGroup(
      endpoints: endpoints,
      buildingService: buildingService,
      roomService: roomService)
  }
  
  /// Create a service group suitable for previews and testing
  ///
  /// This group provides local-compatible services with fixed results.
  /// A network connection is not required to use them.
  public static func preview(
    emulating endpoints: FreeroomsEndpoints
  ) -> ServiceGroup {
    
    let buildingService = FixedBuildingsService(buildings: Building.previewData)
    
    #warning("TODO: Provide some preview rooms")
    let roomService = FixedRoomService(rooms: [])
    
    return ServiceGroup(
      endpoints: endpoints,
      buildingService: buildingService,
      roomService: roomService)
  }
  
}

// MARK: - Application Serviecs

extension JSONDecoder {
  
  public static let freerooms: JSONDecoder = {
    let decoder = JSONDecoder()
    return decoder
  }()
  
}

extension JSONEncoder {
  
  public static let freerooms: JSONEncoder = {
    let encoder = JSONEncoder()
    return encoder
  }()
  
}

extension URLSession {
  
  public static let freerooms: URLSession = {
    let session = URLSession(configuration: .default)
    return session
  }()
  
}
