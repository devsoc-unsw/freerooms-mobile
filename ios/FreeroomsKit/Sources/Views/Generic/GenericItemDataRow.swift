//
//  ItemDataRow.swift
//  CommonUI
//
//  Created by Yanlin Li  on 4/8/2025.
//

public import FreeroomsModels
public import SwiftUI

// MARK: - HeightPreferenceKey

public struct HeightPreferenceKey: PreferenceKey {
  public static let defaultValue: CGFloat = 0

  public static func reduce(
    value: inout CGFloat,
    nextValue: () -> CGFloat)
  {
    // Take the maximum height from all child views
    value = max(value, nextValue())
  }
}

/// A container for list items that have a name and rating
public struct GenericItemDataRowView<AccessoryContent: View>: View {
  private let name: String
  private let overallRating: Double?
  @Binding private var rowHeight: CGFloat?
  private let accessoryContent: AccessoryContent
  
  public init(
    name: String,
    overallRating: Double?,
    rowHeight: Binding<CGFloat?>,
    @ViewBuilder accessoryContent: () -> AccessoryContent = EmptyView.init
  ) {
    self.name = name
    self.overallRating = overallRating
    _rowHeight = rowHeight
    self.accessoryContent = accessoryContent()
  }
  
  @Environment(Theme.self) private var theme
  
  public var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: GenericItemDataRowLayout.contentSpacing) {
        Text(name)
          .bold()
          .foregroundStyle(theme.label.primary)
          .lineLimit(1)
          .truncationMode(.tail)
        accessoryContent
      }

      Spacer()
      if let overallRating = overallRating {
        Text(overallRating.formatted())
        Image(systemName: "star.fill")
          .foregroundStyle(theme.yellow)
          .padding(.trailing)
      }
      Image(systemName: "chevron.right")
    }
  }
}

// MARK: - HasName

@available(*, deprecated, message: "Use GenericItemDataRowView directly instead")
public protocol HasName {
  var name: String { get }
}

// MARK: - HasRating

@available(*, deprecated, message: "Use GenericItemDataRowView directly instead")
public protocol HasRating {
  var overallRating: Double? { get }
}

// MARK: - Room + HasName, HasRating

@available(*, deprecated, message: "Use GenericItemDataRowView directly instead")
extension Room: HasName, HasRating { }

// MARK: - Building + HasName, HasRating

@available(*, deprecated, message: "Use GenericItemDataRowView directly instead")
extension Building: HasName, HasRating { }

// MARK: - GenericItemDataRow

@available(*, deprecated, renamed: "GenericItemDataRowView", message: "Use GenericItemDataRowView as a frame and add your own specialized accessory views")
public struct GenericItemDataRow<T: Equatable & Hashable & Identifiable & HasName & HasRating>: View {

  // MARK: Lifecycle

  public init(rowHeight: Binding<CGFloat?>, item: T) {
    _rowHeight = rowHeight
    self.item = item
  }

  // MARK: Public

  public var body: some View {
    if let room = item as? Room {
      RoomListRow(rowHeight: $rowHeight, room: room)
    } else if let building = item as? Building {
      BuildingListRow(rowHeight: $rowHeight, building: building)
    } else {
      preconditionFailure("Unsupported item type: \(type(of: item as Any))")
    }
  }

  // MARK: Private

  @Environment(Theme.self) private var theme

  @Binding private var rowHeight: CGFloat?

  private let item: T

}

// MARK: - GenericItemDataRowLayout

internal enum GenericItemDataRowLayout {
  static let contentSpacing: CGFloat = 5
  static let statusBadgeCornerRadius: CGFloat = 5
  static let statusBadgeHorizontalPadding: CGFloat = 4
  static let statusBadgeVerticalPadding: CGFloat = 2
}

// MARK: - Preview

#Preview("GenericItemDataRowView") {
  @Previewable @State var rowHeight: CGFloat? = nil
  GenericItemDataRowView(
    name: "hello, world",
    overallRating: 4.2,
    rowHeight: $rowHeight)
  {
    Text("Accessory Content")
  }
  .previewEnvironment()
}

@available(*, deprecated)
#Preview("GenericItemDataRow [Building]") {
  @Previewable @State var rowHeight: CGFloat? = nil
  @Previewable let building = Building.previewData[0]
  GenericItemDataRow(rowHeight: $rowHeight, item: building)
    .previewEnvironment()
}

@available(*, deprecated)
#Preview("GenericItemDataRow [Room]") {
  @Previewable @State var rowHeight: CGFloat? = nil
  @Previewable let room = Room.previewData[0]
  GenericItemDataRow(rowHeight: $rowHeight, item: room)
    .previewEnvironment()
}
