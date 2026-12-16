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

internal struct GenericItemDataRowFrame<Content: View>: View {
  @Binding private var rowHeight: CGFloat?
  
  init(rowHeight: Binding<CGFloat?>) {
    _rowHeight = rowHeight
  }
  
  @Environment(Theme.self) private var theme
  
  var body: some View {
    
  }
}

// MARK: - HasName

@available(*, deprecated)
public protocol HasName {
  var name: String { get }
}

// MARK: - HasRating

@available(*, deprecated)
public protocol HasRating {
  var overallRating: Double? { get }
}

// MARK: - Room + HasName, HasRating

@available(*, deprecated)
extension Room: HasName, HasRating { }

// MARK: - Building + HasName, HasRating

@available(*, deprecated)
extension Building: HasName, HasRating { }

// MARK: - GenericItemDataRow

@available(*, deprecated)
public struct GenericItemDataRow<T: Equatable & Hashable & Identifiable & HasName & HasRating>: View {

  // MARK: Lifecycle

  public init(rowHeight: Binding<CGFloat?>, item: T) {
    _rowHeight = rowHeight
    self.item = item
  }

  // MARK: Public

  public var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: GenericItemDataRowLayout.contentSpacing) {
        Text(item.name)
          .bold()
          .foregroundStyle(theme.label.primary)
          .lineLimit(1)
          .truncationMode(.tail)

        if let room = item as? Room {
          /*
          let isFilterActive = roomViewModel.selectedDate != DateDefaults.selectedDate
          let bookings = roomViewModel.bookingsByRoomId[room.id]
          Text(room.statusTextWhenFiltering(
            referenceInstant: roomViewModel.selectedDate,
            isCustomFilterActive: isFilterActive,
            bookings: bookings))
            .fontWeight(.semibold)
            .foregroundStyle(room.contextualStatusTextColour(
              referenceInstant: roomViewModel.selectedDate,
              isCustomFilterActive: isFilterActive,
              bookings: bookings))
            .padding(.vertical, GenericItemDataRowLayout.statusBadgeVerticalPadding)
            .padding(.horizontal, GenericItemDataRowLayout.statusBadgeHorizontalPadding)
            .background(
              RoundedRectangle(cornerRadius: GenericItemDataRowLayout.statusBadgeCornerRadius)
                .fill(room.contextualStatusBackgroundColor(
                  referenceInstant: roomViewModel.selectedDate,
                  isCustomFilterActive: isFilterActive,
                  bookings: bookings)))
           */
        } else if let building = item as? Building {
          Text("^[\(building.numberOfAvailableRooms ?? 0) room](inflect: true) available")
        }
      }

      Spacer()
      if let overallRating = item.overallRating {
        Text(overallRating.formatted())
        Image(systemName: "star.fill")
          .foregroundStyle(theme.yellow)
          .padding(.trailing)
      }
      Image(systemName: "chevron.right")
    }
  }

  // MARK: Private

  @Environment(Theme.self) private var theme
//  @Environment(LiveRoomViewModel.self) private var roomViewModel

  @Binding private var rowHeight: CGFloat?

  private let item: T

}

// MARK: - GenericItemDataRowLayout

private enum GenericItemDataRowLayout {
  static let contentSpacing: CGFloat = 5
  static let statusBadgeCornerRadius: CGFloat = 5
  static let statusBadgeHorizontalPadding: CGFloat = 4
  static let statusBadgeVerticalPadding: CGFloat = 2
}

/*

#Preview {
  @Previewable @State var height: CGFloat? = nil
  let viewModel: LiveRoomViewModel = PreviewRoomViewModel()

  GenericItemDataRow(
    rowHeight: $height,
    item: Room.exampleOne)
    .defaultTheme()
    .environment(viewModel)
}

*/
