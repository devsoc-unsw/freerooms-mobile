//
//  FreeroomsRootTab.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 25/12/2026.
//

public import AppIntents
public import FreeroomsViewModels

public enum FreeroomsRootTab: String {
  case buildings = "Buildings"
  case map = "Map"
  case rooms = "Rooms"
  case bookings = "Bookings"
  
  public init?(_ freeroomsTab: FreeroomsTab) {
    switch freeroomsTab {
    case .buildings:
      self = .buildings
    case .map:
      self = .map
    case .rooms:
      self = .rooms
    case .bookings:
      self = .bookings
    @unknown default:
      return nil
    }
  }
  
  public var freeroomsTab: FreeroomsTab {
    switch self {
    case .buildings:
      return .buildings
    case .map:
      return .map
    case .rooms:
      return .rooms
    case .bookings:
      return .bookings
    }
  }
  
}

extension FreeroomsRootTab: AppEnum {
  
  static public let typeDisplayRepresentation: TypeDisplayRepresentation = "Freerooms Tab"
  
  static public let caseDisplayRepresentations: [FreeroomsRootTab: DisplayRepresentation] = [
    .buildings: DisplayRepresentation(title: "Buildings"),
    .map: DisplayRepresentation(title: "Map"),
    .rooms: DisplayRepresentation(title: "Rooms"),
    .bookings: DisplayRepresentation(title: "Bookings"),
  ]
  
}
