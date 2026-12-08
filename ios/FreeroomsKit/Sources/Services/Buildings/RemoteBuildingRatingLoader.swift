//
//  RemoteBuildingRatingLoader.swift
//  Buildings
//
//  Created by Chris Wong on 11/9/2025.
//

public import Foundation
import VISOR
public import VISORTestDoubles

// MARK: - BuildingRatingLoader

@GenerateStub(.sendable)
@available(*, deprecated, message: "Use BuildingLoader directly")
public protocol BuildingRatingLoader: Sendable {
  func fetch(buildingID: String) async -> Result<Double, BuildingRatingLoaderError>
}

// MARK: - BuildingRatingLoaderError

@available(*, deprecated, message: "Use BuildingLoader directly")
public enum BuildingRatingLoaderError: Error {
  case connectivity
  case invalidURL
}

// MARK: - RemoteBuildingRatingLoader

@available(*, deprecated, message: "Use BuildingLoader directly")
public struct RemoteBuildingRatingLoader: BuildingRatingLoader {

  // MARK: Lifecycle

  public init(client: any HTTPClient, baseURL: URL, statusEndpointPath: String = "/api/buildingRating/") {
    self.client = client
    self.baseURL = baseURL
    self.statusEndpointPath = statusEndpointPath
  }

  // MARK: Public

  public func fetch(buildingID: String) async -> Result<Double, BuildingRatingLoaderError> {
    guard let url = URL(string: statusEndpointPath + buildingID, relativeTo: baseURL) else {
      return .failure(.invalidURL)
    }

    let loader = NetworkCodableLoader<RemoteBuildingRatingResponse>(client: client, url: url)

    switch await loader.fetch() {
    case .success(let response):
      return .success(response.overallRating)
    case .failure:
      return .failure(.connectivity)
    }
  }

  // MARK: Private

  private let client: any HTTPClient
  private let baseURL: URL
  private let statusEndpointPath: String
}

internal struct RemoteBuildingRatingResponse: Codable, Sendable {
  internal let buildingId: String
  internal let overallRating: Double

  internal init(buildingId: String, overallRating: Double) {
    self.buildingId = buildingId
    self.overallRating = overallRating
  }
}
