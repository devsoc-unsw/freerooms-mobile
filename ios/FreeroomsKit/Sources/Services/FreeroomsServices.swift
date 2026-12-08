//
//  FreeroomsServices.swift
//  Freerooms
//
//  Created by Matthew Yuen on 28/11/2026.
//

public import Apollo
public import Foundation

/// A group of dependencies and services for `ViewModel`s
///
/// This groups application services and loaders together for convenience
public final class FreeroomsServices: Sendable {
  
  // Endpoints
  public let endpoints: FreeroomsEndpoints
  
  // Networking
  public let httpClient: any HTTPSession
  
  // Apollo
  public let apolloStore: ApolloStore
  public let apolloClient: ApolloClient
  
  // Loaders
  public let buildingLoader: any BuildingLoader
  public let roomStatusLoader: any RoomStatusLoader
  
  // Services
  public let buildingService: any BuildingServiceProtocol
  
  public init(
    endpoints: FreeroomsEndpoints,
    httpClient: any HTTPSession,
    apolloStore: ApolloStore,
    apolloClient: ApolloClient,
    buildingLoader: any BuildingLoader,
    roomStatusLoader: any RoomStatusLoader,
    buildingService: any BuildingServiceProtocol)
  {
    self.endpoints = endpoints
    self.httpClient = httpClient
    self.apolloStore = apolloStore
    self.apolloClient = apolloClient
    self.buildingLoader = buildingLoader
    self.roomStatusLoader = roomStatusLoader
    self.buildingService = buildingService
  }
  
  /// Create the default **live** service group
  ///
  /// - Parameters:
  ///   - endpoints: The endpoints to use
  ///
  /// > Important:
  /// > Do not call this multiple times, keep the service group after creation.
  public static func makeDefault(
    using endpoints: FreeroomsEndpoints = .production
  ) -> FreeroomsServices {
    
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
    
    // Building service
    let buildingService = BuildingService(
      buildingLoader: buildingLoader)
    
    return FreeroomsServices(
      endpoints: endpoints,
      httpClient: httpSession,
      apolloStore: apolloStore,
      apolloClient: apolloClient,
      buildingLoader: buildingLoader,
      roomStatusLoader: roomStatusLoader,
      buildingService: buildingService)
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
