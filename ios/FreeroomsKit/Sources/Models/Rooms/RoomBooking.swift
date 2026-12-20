//
//  RoomBooking.swift
//  Rooms
//
//  Created by Chris Wong on 4/9/2025.
//

public import Foundation

public struct RoomBooking: Equatable, Sendable, Hashable {

  // MARK: Lifecycle

  public init(bookingType: String, end: Date, name: String, start: Date) {
    self.bookingType = bookingType
    self.end = end
    self.name = name
    self.start = start
  }

  // MARK: Public

  public static let exampleOne = RoomBooking(
    bookingType: "CLASS",
    end: try! formatStyle.parse("2025-11-11T23:30:00.000Z"),
    name: "COMM2501 LAB",
    start: try! formatStyle.parse("2025-11-11T22:00:00.000Z"))

  public static let twoAMToThreePM = RoomBooking(
    bookingType: "CLASS",
    end: try! formatStyle.parse("2026-03-24T04:00:30.000Z"),
    name: "COMM2501 LAB",
    start: try! formatStyle.parse("2026-03-23T15:00:30.000Z"))

  public static let exampleTwo = RoomBooking(
    bookingType: "CLASS",
    end: try! formatStyle.parse("2025-11-12T01:00:00.000Z"),
    name: "COMM2501 LAB",
    start: try! formatStyle.parse("2025-11-11T23:30:00.000Z"))

  public static let exampleThree = RoomBooking(
    bookingType: "CLASS",
    end: try! formatStyle.parse("2025-11-12T02:30:00.000Z"),
    name: "COMM2501 LAB",
    start: try! formatStyle.parse("2025-11-12T01:00:00.000Z"))

  public static let exampleFour = RoomBooking(
    bookingType: "CLASS",
    end: try! formatStyle.parse("2025-11-12T04:00:00.000Z"),
    name: "COMM2501 LAB",
    start: try! formatStyle.parse("2025-11-12T02:30:00.000Z"))

  public let bookingType: String
  public let end: Date
  public let name: String
  public let start: Date

  // MARK: Private
  
  private static var formatStyle: Date.ISO8601FormatStyle {
    let formatStyle = Date.ISO8601FormatStyle()
    return formatStyle
  }

}
