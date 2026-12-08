//
//  Building.swift
//  Buildings
//
//  Created by Anh Nguyen on 12/1/2025.
//

import Foundation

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

// MARK: - Building Preview Data

extension Building {
  
  /// A collection of preview buildings
  ///
  /// - Warning:
  ///   Do not use this property in shipping code.
  ///   It is **not guaranteed to exist** in release mode.
  public static var previewData: [Building] {
    // Taken 8/12/2026 - 23:35:55
    return [
      Building(
        name: "AGSM",
        id: "K-G27",
        latitude: -33.918520000000001,
        longitude: 151.23566400000001,
        aliases: [],
        numberOfAvailableRooms: 9,
        overallRating: 4,
      ),
      Building(
        name: "Ainsworth Building",
        id: "K-J17",
        latitude: -33.918526999999997,
        longitude: 151.23125999999999,
        aliases: [],
        numberOfAvailableRooms: 16,
        overallRating: 3.3999999999999999,
      ),
      Building(
        name: "Biological Sciences (West)",
        id: "K-D26",
        latitude: -33.917380999999999,
        longitude: 151.23540299999999,
        aliases: [],
        numberOfAvailableRooms: 8,
        overallRating: 0,
      ),
      Building(
        name: "Biological Sciences",
        id: "K-E26",
        latitude: -33.917681999999999,
        longitude: 151.235736,
        aliases: [],
        numberOfAvailableRooms: 6,
        overallRating: 3.3999999999999999,
      ),
      Building(
        name: "Blockhouse",
        id: "K-G6",
        latitude: -33.916936999999997,
        longitude: 151.22682599999999,
        aliases: [],
        numberOfAvailableRooms: 42,
        overallRating: 3.7000000000000002,
      ),
      Building(
        name: "Civil Engineering Building",
        id: "K-H20",
        latitude: -33.918233999999998,
        longitude: 151.23283499999999,
        aliases: [],
        numberOfAvailableRooms: 8,
        overallRating: 0,
      ),
      Building(
        name: "Colombo Building",
        id: "K-B16",
        latitude: -33.915902000000003,
        longitude: 151.23136700000001,
        aliases: [],
        numberOfAvailableRooms: 5,
        overallRating: 0,
      ),
      Building(
        name: "Computer Science & Eng (K17)",
        id: "K-K17",
        latitude: -33.918928999999999,
        longitude: 151.231055,
        aliases: [],
        numberOfAvailableRooms: 7,
        overallRating: 5,
      ),
      Building(
        name: "Dalton Building",
        id: "K-F12",
        latitude: -33.917501999999999,
        longitude: 151.229353,
        aliases: [],
        numberOfAvailableRooms: 1,
        overallRating: 0,
      ),
      Building(
        name: "Patricia OShane",
        id: "K-E19",
        latitude: -33.917177000000002,
        longitude: 151.23251099999999,
        aliases: [],
        numberOfAvailableRooms: 8,
        overallRating: 0,
      ),
      Building(
        name: "Electrical Engineering Bldg",
        id: "K-G17",
        latitude: -33.917789999999997,
        longitude: 151.23150000000001,
        aliases: [],
        numberOfAvailableRooms: 19,
        overallRating: 2.7999999999999998,
      ),
      Building(
        name: "Esme Timbery Creative Practice",
        id: "K-D8",
        latitude: -33.916049204139568,
        longitude: 151.2276007926566,
        aliases: [],
        numberOfAvailableRooms: 2,
        overallRating: 0,
      ),
      Building(
        name: "June Griffith",
        id: "K-F10",
        latitude: -33.917107999999999,
        longitude: 151.228826,
        aliases: [],
        numberOfAvailableRooms: 12,
        overallRating: 3.7000000000000002,
      ),
      Building(
        name: "Gordon Jacqueline Samuels",
        id: "K-F25",
        latitude: -33.917892000000002,
        longitude: 151.235139,
        aliases: [],
        numberOfAvailableRooms: 5,
        overallRating: 0,
      ),
      Building(
        name: "Anita B Lawrence Centre",
        id: "K-H13",
        latitude: -33.917876,
        longitude: 151.23005699999999,
        aliases: [],
        numberOfAvailableRooms: 44,
        overallRating: 3.1000000000000001,
      ),
      Building(
        name: "Health Translation Hub",
        id: "K-C29",
        latitude: -33.916883931643184,
        longitude: 151.23675216452733,
        aliases: [],
        numberOfAvailableRooms: 12,
        overallRating: 0,
      ),
      Building(
        name: "Integrated Acute Services Bldg",
        id: "K-F31",
        latitude: -33.918249161416838,
        longitude: 151.23740997626882,
        aliases: [],
        numberOfAvailableRooms: 8,
        overallRating: 0,
      ),
      Building(
        name: "John Goodsell Building",
        id: "K-F20",
        latitude: -33.917492000000003,
        longitude: 151.23271199999999,
        aliases: [],
        numberOfAvailableRooms: 2,
        overallRating: 1,
      ),
      Building(
        name: "John Niland Scientia",
        id: "K-G19",
        latitude: -33.917999999999999,
        longitude: 151.23239000000001,
        aliases: [],
        numberOfAvailableRooms: 1,
        overallRating: 5,
      ),
      Building(
        name: "Keith Burrows Theatre",
        id: "K-J14",
        latitude: -33.918207000000002,
        longitude: 151.230109,
        aliases: [],
        numberOfAvailableRooms: 1,
        overallRating: 0,
      ),
      Building(
        name: "Law Building",
        id: "K-F8",
        latitude: -33.917003999999999,
        longitude: 151.227791,
        aliases: [],
        numberOfAvailableRooms: 18,
        overallRating: 0,
      ),
      Building(
        name: "Main Library",
        id: "K-F21",
        latitude: -33.917527999999997,
        longitude: 151.233439,
        aliases: [],
        numberOfAvailableRooms: 5,
        overallRating: 5,
      ),
      Building(
        name: "Material Science & Engineering",
        id: "K-E10",
        latitude: -33.916457999999999,
        longitude: 151.22845899999999,
        aliases: [],
        numberOfAvailableRooms: 13,
        overallRating: 0,
      ),
      Building(
        name: "Mathews Building",
        id: "K-F23",
        latitude: -33.917740999999999,
        longitude: 151.23456300000001,
        aliases: [],
        numberOfAvailableRooms: 30,
        overallRating: 5,
      ),
      Building(
        name: "Mathews Theatres",
        id: "K-D23",
        latitude: -33.917178,
        longitude: 151.23417699999999,
        aliases: [],
        numberOfAvailableRooms: 0,
        overallRating: 5,
      ),
      Building(
        name: "Morven Brown Building",
        id: "K-C20",
        latitude: -33.916792000000001,
        longitude: 151.23282800000001,
        aliases: [],
        numberOfAvailableRooms: 13,
        overallRating: 3,
      ),
      Building(
        name: "Newton Building",
        id: "K-J12",
        latitude: -33.918120000000002,
        longitude: 151.22921099999999,
        aliases: [],
        numberOfAvailableRooms: 2,
        overallRating: 0,
      ),
      Building(
        name: "Old Main Building",
        id: "K-K15",
        latitude: -33.918506999999998,
        longitude: 151.229457,
        aliases: [],
        numberOfAvailableRooms: 15,
        overallRating: 1,
      ),
      Building(
        name: "Physics Theatre",
        id: "K-K14",
        latitude: -33.918514000000002,
        longitude: 151.23008200000001,
        aliases: [],
        numberOfAvailableRooms: 5,
        overallRating: 0,
      ),
      Building(
        name: "Quadrangle Building",
        id: "K-E15",
        latitude: -33.917264000000003,
        longitude: 151.23095499999999,
        aliases: [],
        numberOfAvailableRooms: 30,
        overallRating: 4.5,
      ),
      Building(
        name: "Rex Vowels Theatre",
        id: "K-F17",
        latitude: -33.917535999999998,
        longitude: 151.231493,
        aliases: [],
        numberOfAvailableRooms: 1,
        overallRating: 0,
      ),
      Building(
        name: "Rupert Myers Building",
        id: "K-M15",
        latitude: -33.919533000000001,
        longitude: 151.23055199999999,
        aliases: [],
        numberOfAvailableRooms: 16,
        overallRating: 5,
      ),
      Building(
        name: "Science & Engineering Building",
        id: "K-E8",
        latitude: -33.916539999999998,
        longitude: 151.227689,
        aliases: [],
        numberOfAvailableRooms: 7,
        overallRating: 5,
      ),
      Building(
        name: "Science Theatre",
        id: "K-F13",
        latitude: -33.917203999999998,
        longitude: 151.22983099999999,
        aliases: [],
        numberOfAvailableRooms: 0,
        overallRating: 1,
      ),
      Building(
        name: "Sir John Clancy Auditorium",
        id: "K-C24",
        latitude: -33.916960000000003,
        longitude: 151.234542,
        aliases: [],
        numberOfAvailableRooms: 0,
        overallRating: 0,
      ),
      Building(
        name: "Squarehouse",
        id: "K-E4",
        latitude: -33.916184999999999,
        longitude: 151.22628399999999,
        aliases: [],
        numberOfAvailableRooms: 15,
        overallRating: 4,
      ),
      Building(
        name: "Tyree Energy Technology",
        id: "K-H6",
        latitude: -33.917721,
        longitude: 151.22689700000001,
        aliases: [],
        numberOfAvailableRooms: 11,
        overallRating: 3,
      ),
      Building(
        name: "Business School",
        id: "K-E12",
        latitude: -33.916800000000002,
        longitude: 151.22961100000001,
        aliases: [],
        numberOfAvailableRooms: 18,
        overallRating: 3.5,
      ),
      Building(
        name: "Goldstein",
        id: "K-D16",
        latitude: -33.916584999999998,
        longitude: 151.23139399999999,
        aliases: [],
        numberOfAvailableRooms: 8,
        overallRating: 5,
      ),
      Building(
        name: "Vallentine Annexe",
        id: "K-H22",
        latitude: -33.918306000000001,
        longitude: 151.23330100000001,
        aliases: [],
        numberOfAvailableRooms: 1,
        overallRating: 0,
      ),
      Building(
        name: "Wallace Wurth Building",
        id: "K-C27",
        latitude: -33.916744000000001,
        longitude: 151.235681,
        aliases: [],
        numberOfAvailableRooms: 28,
        overallRating: 0,
      ),
      Building(
        name: "Webster Building",
        id: "K-G14",
        latitude: -33.917639999999999,
        longitude: 151.23061100000001,
        aliases: [],
        numberOfAvailableRooms: 25,
        overallRating: 5,
      ),
      Building(
        name: "Webster Theatres",
        id: "K-G15",
        latitude: -33.917434999999998,
        longitude: 151.23066800000001,
        aliases: [],
        numberOfAvailableRooms: 2,
        overallRating: 0,
      ),
      Building(
        name: "Willis Annexe",
        id: "K-J18",
        latitude: -33.918778000000003,
        longitude: 151.231675,
        aliases: [],
        numberOfAvailableRooms: 8,
        overallRating: 4,
      )
    ]
  }
  
}
