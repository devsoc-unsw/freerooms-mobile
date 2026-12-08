//
//  BuildingService.swift
//  Buildings
//
//  Created by Anh Nguyen on 22/4/2025.
//

import VISOR
public import VISORObservation
import VISORTestDoubles
import DevSocAPI
public import FreeroomsModels

/// Provides information about `Building`s
///
/// This service provides an observable ``source``, allowing shown buildings to update automatically
/// even if an update or refresh was triggered somewhere else in the application.
// @GenerateSpy does not support effectful property accessor requirements (from macro 'GenerateSpy')
// @GenerateSpy(.sendable)
// @GenerateStub does not support effectful property accessor requirements (from macro 'GenerateStub')
// @GenerateStub(.sendable)
public protocol BuildingServiceProtocol: AnyObject, Sendable {
  
  /// An `ObservationSource` that produces updates on when the list of buildings changes
  ///
  /// `ObservationSource` conforms to `AsyncSequence`, but `ViewModel`s can also bind
  /// to it to update UI.
  ///
  /// To potentially update this value, call ``fetchBuildings()``. This value starts as `nil`.
  @DefaultValue(ObservationSource<[Building]?>.constant(nil))
  var source: ObservationSource<[Building]?> { get }
  
  /// Whether the service has **successfully** fetched buildings at least once
  ///
  /// This can be checked to prevent unnecessary fetches
  var hasFetched: Bool { get async }
  
  /// Fetches the latest status of buildings
  ///
  /// The result can be discarded, as the update can also be observed though ``source``.
  /// When an error occurs, a `nil` update to ``source`` will be published.
  @discardableResult
  func fetchBuildings() async throws -> [Building]
  
  /// Fetches buildings only if they haven't already been fetched
  ///
  /// - Returns:
  ///   An array of `Building`s, or `nil` if no fetch was required
  @discardableResult
  func fetchBuildingsIfNeeded() async throws -> [Building]?
  
}

extension BuildingServiceProtocol {
  
  public func fetchBuildingsIfNeeded() async throws -> [Building]? {
    guard await !hasFetched else { return nil }
    return try await fetchBuildings()
  }
  
}

public final actor BuildingService: BuildingServiceProtocol {
  private nonisolated let channel = ObservationChannel<[Building]?>(nil)
  private let buildingLoader: any BuildingLoader
  
  public init(
    buildingLoader: any BuildingLoader)
  {
    self.buildingLoader = buildingLoader
  }
  
  public nonisolated var source: ObservationSource<[Building]?> {
    channel.source
  }
  
  public var hasFetched: Bool = false
  
  @discardableResult
  public func fetchBuildings() async throws -> [Building] {
    do {
      let buildings = try await buildingLoader.fetch()
      channel.publish(buildings)
      hasFetched = true
      return buildings
    } catch {
      channel.publish(nil)
      throw error
    }
  }
  
}

/// A ``BuildingServiceProtocol`` that always returns the same buildings
///
/// This is useful for testing or previews
public final actor FixedBuildingsService: BuildingServiceProtocol {
  private nonisolated let channel = ObservationChannel<[Building]?>(nil)
  private let buildings: [Building]
  private let delay: Duration?
  
  /// Creates a new ``FixedBuildingsService`` with the specified buildings and delay
  ///
  /// - Parameters:
  ///   - buildings: The buildings to return
  ///   - delay: The time to wait before returning. Set to `nil` to not wait.
  public init(
    buildings: [Building],
    delay: Duration? = .milliseconds(500))
  {
    self.buildings = buildings
    self.delay = delay
  }
  
  public nonisolated var source: ObservationSource<[Building]?> {
    channel.source
  }
  
  public var hasFetched: Bool = false
  
  @discardableResult
  public func fetchBuildings() async throws -> [Building] {
    if let delay { try await Task.sleep(for: delay) }
    channel.publish(buildings)
    hasFetched = true
    return buildings
  }
  
}

/*

public typealias GetBuildingsResult = Swift.Result<[Building], FetchBuildingsError>

// MARK: - FetchBuildingsError

public enum FetchBuildingsError: Error {
  case connectivity
}

extension FetchBuildingsError {
  public var clientMessage: String {
    switch self {
    case .connectivity:
      "Failed to fetch buildings. Please check your internet connection."
    }
  }
}

// MARK: - BuildingService

@GenerateStub
public protocol BuildingService {
  func getBuildings() async -> GetBuildingsResult
}

// MARK: - LiveBuildingService

public final class LiveBuildingService: BuildingService {

  // MARK: Lifecycle

  public init(buildingLoader: any BuildingLoader) {
    self.buildingLoader = buildingLoader
  }

  // MARK: Public

  public typealias GetBuildingsResult = Swift.Result<[Building], FetchBuildingsError>

  public func getBuildings() async -> GetBuildingsResult {
    switch await buildingLoader.fetch() {
    case .success(let buildings):
      .success(buildings)
    case .failure:
      .failure(.connectivity)
    }
  }

  // MARK: Private

  private var buildingLoader: any BuildingLoader
}

// MARK: - PreviewBuildingService

public final class PreviewBuildingService: BuildingService {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public func getBuildings() -> GetBuildingsResult {
    .success([
      Building(name: "AGSM", id: "K-E4", latitude: 0, longitude: 0, aliases: [], numberOfAvailableRooms: 1),
      Building(name: "Biological Sciences", id: "K-E8", latitude: 0, longitude: 0, aliases: [], numberOfAvailableRooms: 2),
      Building(
        name: "Biological Sciences (West)",
        id: "K-E10",
        latitude: 0,
        longitude: 0,
        aliases: [],
        numberOfAvailableRooms: 3),
      Building(name: "Matthews Building", id: "K-E12", latitude: 0, longitude: 0, aliases: [], numberOfAvailableRooms: 4),
      Building(
        name: "Morven Brown Building",
        id: "K-C20",
        latitude: -33.916792,
        longitude: 151.232828,
        aliases: [],
        numberOfAvailableRooms: nil),
      Building(
        name: "Wallace Wurth Building",
        id: "K-B16",
        latitude: -33.916744,
        longitude: 151.235681,
        aliases: [],
        numberOfAvailableRooms: nil),
    ])
  }

  public func reloadBuildings() -> GetBuildingsResult {
    getBuildings()
  }
}

*/
