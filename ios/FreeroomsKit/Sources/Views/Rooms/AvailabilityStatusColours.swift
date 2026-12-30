//
//  AvailabilityStatusColours.swift
//  CommonUI
//
//  Created by Gabriella Lianti on 11/11/25.
//

public import FreeroomsModels
public import SwiftUI

// MARK: - Room Status Styling

extension Room {

  // MARK: Public

  public var statusTextColour: Color {
    switch status {
    case .available:
      Theme.default.list.green
    case .availableSoon:
      Theme.default.list.yellow
    case .unavailable:
      Theme.default.list.red
    case .unknown:
      Theme.default.list.gray
    }
  }

  public var statusBackgroundColor: Color {
    switch status {
    case .available:
      Theme.default.list.greenBackground.opacity(Self.availableBackgroundOpacity)
    case .availableSoon:
      Theme.default.list.yellowBackground.opacity(Self.warningBackgroundOpacity)
    case .unavailable:
      Theme.default.list.redBackground.opacity(Self.unavailableBackgroundOpacity)
    case .unknown:
      Theme.default.list.grayBackground.opacity(Self.warningBackgroundOpacity)
    }
  }

  /// Status text color derived from bookings when a custom filter is active.
  /// Falls back to the live `statusTextColour` when inactive or bookings are unavailable.
  @available(*, deprecated, renamed: "statusTextColor", message: "Use statusTextColor directly instead")
  public func contextualStatusTextColour(
    referenceInstant: Date,
    isCustomFilterActive: Bool,
    bookings: [RoomBooking]?)
    -> Color
  {
    if let isFree = isFreeFromBookings(at: referenceInstant, isCustomFilterActive: isCustomFilterActive, bookings: bookings) {
      return isFree ? Theme.default.list.green : Theme.default.list.red
    }
    return statusTextColour
  }

  /// Status background color derived from bookings when a custom filter is active.
  @available(*, deprecated, renamed: "statusBackgroundColor", message: "Use statusBackgroundColor directly instead")
  public func contextualStatusBackgroundColor(
    referenceInstant: Date,
    isCustomFilterActive: Bool,
    bookings: [RoomBooking]?)
    -> Color
  {
    if let isFree = isFreeFromBookings(at: referenceInstant, isCustomFilterActive: isCustomFilterActive, bookings: bookings) {
      return isFree
        ? Theme.default.list.greenBackground.opacity(Self.availableBackgroundOpacity)
        : Theme.default.list.redBackground.opacity(Self.unavailableBackgroundOpacity)
    }
    return statusBackgroundColor
  }

  // MARK: Private

  private static let availableBackgroundOpacity = 0.15
  private static let unavailableBackgroundOpacity = 0.54
  private static let warningBackgroundOpacity = 0.20
}
