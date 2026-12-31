//
//  Room.swift
//  Persistence
//
//  Created by Chris Wong on 26/6/2025.
//

public import Foundation

// MARK: - RoomAvailability

public enum RoomAvailability: String, Codable, Sendable {
  case available
  case availableSoon
  case unavailable
  case unknown

  public init(from status: RoomStatus) {
    self = status.availability
  }
}

// MARK: - Room

public struct Room: Equatable, Identifiable, Hashable, Sendable, Codable {

  // MARK: Lifecycle

  public init(
    abbreviation: String,
    accessibility: [String],
    audioVisual: [String],
    buildingId: String,
    capacity: Int,
    floor: String?,
    id: String,
    infoTechnology: [String],
    latitude: Double,
    longitude: Double,
    microphone: [String],
    name: String,
    school: String,
    seating: String?,
    usage: String,
    service: [String],
    writingMedia: [String],
    status: RoomAvailability = .unknown,
    endTime: Date? = nil,
    overallRating: Double? = nil)
  {
    self.abbreviation = abbreviation
    self.accessibility = accessibility
    self.audioVisual = audioVisual
    self.buildingId = buildingId
    self.capacity = capacity
    self.floor = floor ?? ""
    self.id = id
    self.infoTechnology = infoTechnology
    self.latitude = latitude
    self.longitude = longitude
    self.microphone = microphone
    self.name = name
    self.school = school
    self.seating = seating ?? ""
    self.usage = usage
    self.service = service
    self.writingMedia = writingMedia
    self.status = status
    self.endTime = endTime
    self.overallRating = overallRating
  }

  // MARK: Public

  public static let exampleOne = Room(
    abbreviation: "Col LG01",
    accessibility: [
      "Ventilation - Air conditioning",
      "Weekend Access",
      "Wheelchair access - teaching",
      "Wheelchair access - student",
      "Power at Wall",
    ],
    audioVisual: [
      "Document camera",
    ],
    buildingId: "K-B16",
    capacity: 48,
    floor: "Flat",
    id: "K-B16-LG01",
    infoTechnology: [
      "IT laptop connection",
      "IT Lectern",
      "Video data projector",
      "Web Camera with Microphone",
    ],
    latitude: -33.916155183912196,
    longitude: 151.23130187740358,
    microphone: [
      "IT laptop connection",
      "IT Lectern",
      "Video data projector",
      "Web Camera with Microphone",
    ],
    name: "Colombo LG01",
    school: "UNSW",
    seating: "Movable",
    usage: "TUSM",
    service: [],
    writingMedia: [
      "Whiteboard",
    ],
    overallRating: 4.5)

  public static let exampleTwo = Room(
    abbreviation: "Col LG02",
    accessibility: [
      "Ventilation - Air conditioning",
      "Weekend Access",
      "Wheelchair access - teaching",
      "Wheelchair access - student",
      "Power at Wall",
    ],
    audioVisual: [
      "Document camera",
    ],
    buildingId: "K-B16",
    capacity: 56,
    floor: "Flat",
    id: "K-B16-LG02",
    infoTechnology: [
      "Hybrid Teaching Space",
      "Lecture capture venue",
      "IT laptop connection",
      "IT Lectern",
      "Video data projector",
    ],
    latitude: -33.91602605723141,
    longitude: 151.2313272230597,
    microphone: [
      "Dual Radio Microphones",
    ],
    name: "Colombo LG02",
    school: "UNSW",
    seating: "Movable",
    usage: "TUSM",
    service: [],
    writingMedia: [
      "Whiteboard",
    ])

  public let abbreviation: String
  public let accessibility: [String]
  public let audioVisual: [String]
  public let buildingId: String
  public let capacity: Int
  public let floor: String?
  public let id: String
  public let infoTechnology: [String]
  public let latitude: Double
  public let longitude: Double
  public let microphone: [String]
  public let name: String
  public let school: String
  public let seating: String?
  public let usage: String
  public let service: [String]
  public let writingMedia: [String]
  public var status: RoomAvailability
  public var endTime: Date?
  public var overallRating: Double?

  /// Computed grid reference based on the building ID for campus organization
  public var gridReference: GridReference {
    GridReference.fromBuildingID(buildingID: buildingId)
  }

  /// Gets the current status text for the room status
  public var statusText: String {
    switch (status, endTime) {
    case (.available, let endTime?):
      "Available till \(Room.formatStyle.format(endTime))"
    case (.available, nil):
      "Available"
    case (.availableSoon, let endTime?):
      "Available soon at \(Room.formatStyle.format(endTime))"
    case (.unavailable, let endTime?):
      "Unavailable till \(Room.formatStyle.format(endTime))"
    case (.unavailable, nil):
      "Unavailable"
    case (_, _):
      "Status unavailable"
    }
  }

  /// Computed room number based on the room ID
  public var roomNumber: String {
    let splitID = id.split(separator: "-").map { String($0) }
    guard splitID.count == 3 else { return "?" }
    return splitID[2]
  }

  /// When a custom date/time filter is active and bookings have been loaded, derive
  /// the room's status from the booking schedule instead of the stale live `status`/`endTime`.
  /// Falls back to `statusText` when the filter is inactive or bookings haven't loaded.
  @available(*, deprecated, renamed: "statusText", message: "Use statusText directly instead")
  public func statusTextWhenFiltering(
    referenceInstant: Date,
    isCustomFilterActive: Bool,
    bookings: [RoomBooking]? = nil)
    -> String
  {
    guard isCustomFilterActive else { return statusText }
    guard let bookings else { return statusText }
    return Room.statusFromBookings(at: referenceInstant, bookings: bookings)
  }

  /// Whether the room is free at `referenceInstant` based on its bookings.
  /// Returns `nil` when bookings haven't been loaded or the filter is inactive.
  @available(*, deprecated, renamed: "isFreeFromBookings", message: "Use isFreeFromBookings directly instead")
  public func isFreeFromBookings(
    at referenceInstant: Date,
    isCustomFilterActive: Bool,
    bookings: [RoomBooking]?)
    -> Bool?
  {
    guard isCustomFilterActive, let bookings else { return nil }
    return !bookings.contains { $0.start <= referenceInstant && $0.end > referenceInstant }
  }

  // MARK: Private
  
  @available(*, deprecated, renamed: "formatStye", message: "Use new Date.FormatStyle based API instead")
  private static let timeFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "h:mm a"
    return formatter
  }()
  
  private static var formatStyle: Date.FormatStyle {
    Date.FormatStyle(date: .omitted, time: .shortened)
  }

  // MARK: - Booking-derived status
  
  @available(*, deprecated)
  private static func statusFromBookings(at instant: Date, bookings: [RoomBooking]) -> String {
    if let active = bookings.first(where: { $0.start <= instant && $0.end > instant }) {
      return "Unavailable till \(timeFormatter.string(from: active.end))"
    }
    if let next = bookings.filter({ $0.start > instant }).min(by: { $0.start < $1.start }) {
      return "Available till \(timeFormatter.string(from: next.start))"
    }
    return "Available till end of day"
  }
  
  // MARK: - Placeholder data
  
  private static func placeholder(forIndex index: Int) -> Room {
    return Room(
      abbreviation: "LDG",
      accessibility: ["Loading"],
      audioVisual: ["Loading"],
      buildingId: "LDG",
      capacity: 50,
      floor: "1",
      id: "placeholder-\(index)",
      infoTechnology: ["Loading"],
      latitude: 0.0,
      longitude: 0.0,
      microphone: ["Loading"],
      name: "Loading Room Name",
      school: "UNSW",
      seating: "Movable",
      usage: "TUSM",
      service: ["Loading"],
      writingMedia: ["Whiteboard"],
      status: .available,
      endTime: nil,
      overallRating: 4.0)
  }
  
  /// Get a single placeholder room
  public static var placeholder: Room {
    placeholder(forIndex: 0)
  }
  
  /// Get placeholder rooms to show while loading rooms
  ///
  /// - Parameters:
  ///   - count: The amount of placeholder rooms to generate
  public static func placeholders(count: Int = 6) -> [Room] {
    (0..<count).map(Room.placeholder(forIndex:))
  }
  
}
