//
//  RoomListRow.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 21/12/2026.
//

public import SwiftUI
public import FreeroomsModels

public struct RoomListRow: View {
  @Binding var rowHeight: CGFloat?
  private let room: Room
  
  public init(rowHeight: Binding<CGFloat?>, room: Room) {
    _rowHeight = rowHeight
    self.room = room
  }
  
  public var body: some View {
    GenericItemDataRowView(
      name: room.name,
      overallRating: room.overallRating,
      rowHeight: $rowHeight)
    {
      Text(room.statusText)
        .fontWeight(.semibold)
        .foregroundStyle(room.statusTextColour)
        .padding(.vertical, GenericItemDataRowLayout.statusBadgeVerticalPadding)
        .padding(.horizontal, GenericItemDataRowLayout.statusBadgeHorizontalPadding)
        .background(
          RoundedRectangle(cornerRadius: GenericItemDataRowLayout.statusBadgeCornerRadius)
            .fill(room.statusBackgroundColor))
    }
  }
  
}

#Preview {
  @Previewable @State var rowHeight: CGFloat? = nil
  @Previewable let room = Room.previewData[0]
  List {
    RoomListRow(rowHeight: $rowHeight, room: room)
      .previewEnvironment()
  }
}
