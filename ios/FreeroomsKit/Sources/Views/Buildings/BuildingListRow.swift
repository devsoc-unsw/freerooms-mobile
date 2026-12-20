//
//  BuildingListRow.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 21/12/2026.
//

public import SwiftUI
public import FreeroomsModels

public struct BuildingListRow: View {
  @Binding private var rowHeight: CGFloat?
  private let building: Building
  
  public init(rowHeight: Binding<CGFloat?>, building: Building) {
    _rowHeight = rowHeight
    self.building = building
  }
  
  public var body: some View {
    GenericItemDataRowView(
      name: building.name,
      overallRating: building.overallRating,
      rowHeight: $rowHeight)
    {
      Text("^[\(building.numberOfAvailableRooms ?? 0) free rooms](inflect: true)")
    }
  }
  
}

#Preview {
  @Previewable @State var rowHeight: CGFloat?
  BuildingListRow(rowHeight: $rowHeight, building: .previewData[0])
    .previewEnvironment()
}
