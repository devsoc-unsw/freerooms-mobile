//
//  Building.swift
//  Buildings
//
//  Created by Anh Nguyen on 12/1/2025.
//

public import DevSocAPI
import Foundation
public import Location

// MARK: - CampusBuildings

/// A collection of ``Building``s, split into their locations
public struct CampusBuildings: Sendable, Equatable {
  public var upper: [Building]
  public var middle: [Building]
  public var lower: [Building]

  public init(upper: [Building] = [], middle: [Building] = [], lower: [Building] = []) {
    self.upper = upper
    self.middle = middle
    self.lower = lower
  }
  
  /// Creates a ``CampusBuildings`` from categorising an existing collection of buildings
  ///
  /// The buildings are categorised based on ``GridReference/campusSection``.
  public init(from buildings: some Collection<Building>) {
    var upper: [Building] = []
    var middle: [Building] = []
    var lower: [Building] = []
    
    for building in buildings {
      let gridReference = building.gridReference
      switch gridReference.campusSection {
      case .upper:
        upper.append(building)
      case .middle:
        middle.append(building)
      case .lower:
        lower.append(building)
      }
    }
    
    self.init(upper: upper, middle: middle, lower: lower)
  }
  
  /// Get all the buildings
  ///
  /// Same as:
  /// ```swift
  /// upper + middle + lower
  /// ```
  public var all: [Building] {
    var allBuildings = [Building]()
    allBuildings.reserveCapacity(upper.count + middle.count + lower.count)
    allBuildings.append(contentsOf: upper)
    allBuildings.append(contentsOf: middle)
    allBuildings.append(contentsOf: lower)
    return allBuildings
  }
  
  /// Get buildings based on their `CampusSection`
  public func buildings(for section: CampusSection) -> [Building] {
    switch section {
    case .lower:
      return lower
    case .middle:
      return middle
    case .upper:
      return upper
    }
  }
  
  /// Filter by building, returning a new ``CampusBuildings`` structure containing the results
  public func filter<E: Error>(_ isIncluded: (_ building: Building) throws(E) -> Bool) throws(E) -> CampusBuildings {
    return CampusBuildings(
      upper: try upper.filter(isIncluded),
      middle: try middle.filter(isIncluded),
      lower: try lower.filter(isIncluded))
  }
  
  /// Placeholder buildings to use in `UI`
  public static var placeholder: CampusBuildings {
    let createPlaceholder: (Int) -> Building = { index in
      Building(
        name: "Loading Building Name",
        id: "placeholder-\(index)",
        latitude: 0.0,
        longitude: 0.0,
        aliases: ["LBN"],
        numberOfAvailableRooms: 5,
        overallRating: 4.5)
    }

    // Create 2 placeholders for each section (6 total)
    let upperPlaceholders = (0..<6).map(createPlaceholder)
    let middlePlaceholders = (2..<12).map(createPlaceholder)
    let lowerPlaceholders = (4..<18).map(createPlaceholder)

    return CampusBuildings(upper: upperPlaceholders, middle: middlePlaceholders, lower: lowerPlaceholders)
  }
  
}

// MARK: - Building

/// A building on campus with location information and room availability data.
public nonisolated
struct Building: Equatable, Identifiable, Hashable, Sendable, Codable {

  // MARK: Lifecycle

  /// Creates a new building with the specified properties.
  /// - Parameters:
  ///   - name: The display name of the building
  ///   - id: Unique identifier for the building (e.g., "K-J17")
  ///   - latitude: Geographic latitude coordinate
  ///   - longitude: Geographic longitude coordinate
  ///   - aliases: Alternative names or abbreviations for the building
  ///   - numberOfAvailableRooms: Optional count of currently available rooms
  ///   - overallRating: Optional overall rating of current building based on rated rooms
  public init(
    name: String,
    id: String,
    latitude: Double,
    longitude: Double,
    aliases: [String],
    numberOfAvailableRooms: Int? = nil,
    overallRating: Double? = nil)
  {
    self.name = name
    self.id = id
    self.latitude = latitude
    self.longitude = longitude
    self.aliases = aliases
    self.numberOfAvailableRooms = numberOfAvailableRooms
    self.overallRating = overallRating
  }

  // MARK: Public

  public let name: String
  public let id: String
  public let latitude: Double
  public let longitude: Double
  public let aliases: [String]
  public var numberOfAvailableRooms: Int?
  public var overallRating: Double?

  /// Computed grid reference based on the building ID for campus organization
  public var gridReference: GridReference {
    GridReference.fromBuildingID(buildingID: id)
  }

  public var availabilityStatus: AvailabilityStatus {
    AvailabilityStatus(numberOfAvailableRooms)
  }
}

// MARK: - GridReference

public struct GridReference {
  public let campusCode: String
  public let sectionCode: String
  public let sectionNumber: Int
  public let campusSection: CampusSection

  public static func fromBuildingID(buildingID: String) -> GridReference {
    let splitID = buildingID.split(separator: "-").map { String($0) }
    guard splitID.count == 2 else { return defaultGridReference() }

    let campusCode = splitID[0]
    let section = splitID[1]

    let startIndex = section.startIndex
    let secondIndex = section.index(after: startIndex)

    let sectionLetter = String(section[startIndex])
    guard let sectionNumber = Int(String(section[secondIndex...])) else {
      return defaultGridReference()
    }

    let campusSection = CampusSection(sectionNumber)

    return GridReference(
      campusCode: campusCode,
      sectionCode: sectionLetter,
      sectionNumber: sectionNumber,
      campusSection: campusSection)
  }

  public static func defaultGridReference() -> GridReference {
    GridReference(
      campusCode: "?",
      sectionCode: "?",
      sectionNumber: 0,
      campusSection: .upper)
  }
}

// MARK: - AvailabilityStatus

public enum AvailabilityStatus: String, Sendable {

  case available, crowded, unavailable, missing

  // MARK: Lifecycle

  public init(_ rawValue: Int?) {
    // Probably shouldn't appropriate the `RawRepresentable/init(_:)` requirement for this
    guard let rawValue else {
      self = .missing
      return
    }

    switch rawValue {
    case Self.availableRoomThreshold...:
      self = .available
    case Self.crowdedRoomRange:
      self = .crowded
    case Self.noAvailableRooms:
      self = .unavailable
    default:
      self = .missing
    }
  }

  // MARK: Private

  private static let availableRoomThreshold = 5
  private static let crowdedRoomRange = 1...4
  private static let noAvailableRooms = 0
}

// MARK: - BuildingFilterOptions

@available(*, deprecated)
public enum BuildingFilterOptions: Sendable {
  case Alphabetical, Location, CampusSection
}

// MARK: - Conversion from GraphQL Building

extension Building {

  public nonisolated init?(from graphQLBuilding: DevSocAPI.AllBuildingsQuery.Data.Building) {
    // Make sure the lat and long are valid
    guard let lat = Double(graphQLBuilding.lat), let long = Double(graphQLBuilding.long) else {
      return nil
    }

    // Create the Building
    self.init(
      name: graphQLBuilding.name,
      id: graphQLBuilding.id,
      latitude: lat,
      longitude: long,
      aliases: [])
  }

}
