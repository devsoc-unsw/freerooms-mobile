//
//  ServiceGroup.swift
//  Freerooms
//
//  Created by Matthew Yuen on 28/11/2026.
//

import Apollo
import FreeroomsModels
import SwiftData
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
  public let buildingService: any BuildingService
  public let roomService: any RoomService
  public let userService: any UserService
  
  /// Creates a service group by manually specifying services
  public init(
    endpoints: FreeroomsEndpoints,
    buildingService: any BuildingService,
    roomService: any RoomService,
    userService: any UserService)
  {
    self.endpoints = endpoints
    self.buildingService = buildingService
    self.roomService = roomService
    self.userService = userService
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
  ) throws -> ServiceGroup {
    
    // Get the URLSession
    let httpSession = URLSession.freerooms
    
    // Create the Apollo Store with cache
    let apolloStore = ApolloStore(cache: InMemoryNormalizedCache())
    
    // Create the Apollo Client using the store
    let apolloClient = FreeroomsBackend.createLiveApolloClient(
      for: endpoints.hasuragres,
      using: apolloStore,
      urlSession: httpSession)
    
    // Model Container
    let modelContainer = try Self.createModelContainer(inMemory: false)
    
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
    
    // Room Status Loader
    let roomBookingLoader = LiveRoomBookingLoader(
      session: httpSession,
      baseURL: endpoints.backend)
    
    // Room Rating Loader
    let roomRatingLoader = LiveRoomRatingLoader(
      session: httpSession,
      baseURL: endpoints.backend)
    
    // Building Service
    let buildingService = LiveBuildingService(
      buildingLoader: buildingLoader)
    
    // Room Service
    let roomService = LiveRoomService(
      roomLoader: roomLoader,
      roomBookingLoader: roomBookingLoader,
      roomRatingLoader: roomRatingLoader)
    
    // User Service
    let userService = SwiftDataUserService(
      modelContainer: modelContainer)
    
    return ServiceGroup(
      endpoints: endpoints,
      buildingService: buildingService,
      roomService: roomService,
      userService: userService)
  }
  
  
  /// Create a service group suitable for previews and testing
  ///
  /// This group provides local-compatible services with fixed results.
  /// A network connection is not required to use them.
  ///
  /// - Important:
  ///   If ``hasPreviewSupport`` is `false`, this function will trap.
  ///
  /// - Parameters:
  ///   - endpoints: The simulated endpoints. These won't actually be used.
  ///   - delay: The delay to add to simulated network request. Pass `nil` for no delay.
  public static func preview(
    emulating endpoints: FreeroomsEndpoints = .production,
    delay: Duration? = .seconds(1)
  ) -> ServiceGroup {
#if FREEROOMS_INCLUDE_PREVIEW_DATA
    let buildingService = FixedBuildingsService(buildings: Building.previewData, delay: delay)
    let roomService     = FixedRoomService(rooms: Room.previewData, delay: delay)
    let userService     = InMemoryUserService()
    
    return ServiceGroup(
      endpoints: endpoints,
      buildingService: buildingService,
      roomService: roomService,
      userService: userService)
#else
    fatalError("Define FREEROOMS_INCLUDE_PREVIEW_DATA to enable preview support")
#endif
  }
  
  /// Checks if the application was built with preview data support
  ///
  /// Controlled by the define `FREEROOMS_INCLUDE_PREVIEW_DATA` in `FreeroomsKit`.
  ///
  /// - Note:
  ///   Preview data is conditionally compiled into the binary,
  ///   as we don't want to bloat the production build with preview data.
  public static var hasPreviewSupport: Bool {
#if FREEROOMS_INCLUDE_PREVIEW_DATA
    return true
#else
    return false
#endif
  }
  
  internal static func createModelContainer(inMemory: Bool = false) throws -> ModelContainer {
    let schema = Schema(SwiftDataUserService.persistentModels)
    let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
    let container = try ModelContainer(for: schema, configurations: configuration)
    return container
  }
  
}

// MARK: - Application Serviecs

extension JSONDecoder {
  
  /// The shared `JSONDecoder`
  ///
  /// Use this decoder to prevent allocating separate decoders.
  ///
  /// > Warning:
  /// > **Do not** change the decoder's configuration.
  public static let freerooms: JSONDecoder = {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return decoder
  }()
  
}

extension JSONEncoder {
  
  /// The shared `JSONEncoder`
  ///
  /// Use this decoder to prevent allocating separate encoders.
  ///
  /// > Warning:
  /// > **Do not** change the encoder's configuration.
  public static let freerooms: JSONEncoder = {
    let encoder = JSONEncoder()
    return encoder
  }()
  
}

extension URLSession {
  
  /// The shared `URLSession`
  ///
  /// This allows for session configurations to be shared across the application.
  /// Prefer using this over `URLSession.default`.
  public static let freerooms: URLSession = {
    let configuration = URLSessionConfiguration.default
    return URLSession(configuration: configuration)
  }()
  
}
