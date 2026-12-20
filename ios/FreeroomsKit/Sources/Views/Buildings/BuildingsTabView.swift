//
//  BuildingsTabView.swift
//  Buildings
//
//  Created by Yanlin Li  on 3/7/2025.
//

import FreeroomsCompatability
import FreeroomsModels
public import FreeroomsViewModels
public import SwiftUI
public import VISOR

@LazyViewModel(BuildingsViewModel.self)
public struct BuildingsTabView<ContentBuilder: FreeroomsContentBuilding>: View {
  let contentBuilder: ContentBuilder
  
  public init(contentBuilder: ContentBuilder) {
    self.contentBuilder = contentBuilder
  }
  
  @ViewBuilder
  public func readyContent(
    viewModel: BuildingsViewModel,
    state: BuildingsViewModel.State,
    bindings: ViewModelBindings<BuildingsViewModel>
  ) -> some View {
    RouterStack(
      parentRouter: viewModel.router,
      root: .buildings,
      pushContent: contentBuilder.pushContent)
    {
      BuildingsTabContent(state: state, send: send, bindings: bindings)
        .onFirstAppear {
          send(.loadBuildingsIfNeeded)
        }
    }
  }
  
}
 
private struct BuildingsTabContent: View {
  let state: BuildingsViewModel.State
  let send: ViewModelActionSender<BuildingsViewModel>
  let bindings: ViewModelBindings<BuildingsViewModel>
  
  @State private var rowHeight: CGFloat?
  
  var body: some View {
    mainContent
  }
/*

  @ViewBuilder
  func buildingsCardSegment(for campus: String, from buildings: [Building]) -> some View {
    Section {
      LazyVGrid(columns: columns, spacing: BuildingsTabLayout.cardGridSpacing) {
        ForEach(buildings) { building in
          GenericCardView(
            path: $path,
            cardWidth: $cardWidth,
            building: building,
            buildings: buildings,
            isLoading: buildingViewModel.isLoading,
            isFavourite: .constant(false),
            imageProvider: { roomID in
              BuildingImage[roomID]
            })
        }
      }
      .padding(.horizontal, BuildingsTabLayout.cardGridHorizontalPadding)
      // .listRowSeparator(.hidden)
      // .listRowBackground(Color.clear)
    } header: {
      HStack {
        Text(campus)
          .textCase(.uppercase)
          .foregroundStyle(theme.label.primary)
          .padding(.leading, BuildingsTabLayout.sectionLabelLeadingPadding)
        Spacer()
      }
      .padding(.top, BuildingsTabLayout.sectionHeaderTopPadding)
    }
  }
 
*/

  @ViewBuilder
  private func buildingsListSegment(
    for section: CampusSection,
    label: LocalizedStringKey,
    buildings: CampusBuildings?)
    -> some View
  {
    if let buildings = buildings?.buildings(for: section) {
      Section {
        ForEach(buildings.polyfillEnumerated(), id: \.element.id) { (index, building) in
          GenericListRowView(
            rowHeight: $rowHeight,
            item: building,
            index: index,
            itemCount: buildings.count,
            isLoading: state.isLoading,
            onSelect: {
              send(.didSelectBuilding($0.id))
            },
            imageProvider: {
              BuildingImage[$0, .small]
            })
          { building in
            BuildingListRow(rowHeight: $rowHeight, building: building)
          }
          .padding(.vertical, BuildingsTabLayout.listRowVerticalPadding)
        }
      } header: {
        Text(label)
          .textCase(.uppercase)
          .foregroundStyle(theme.label.primary)
      }
    } else {
      EmptyView()
    }
  }

  // MARK: Private

  @Environment(Theme.self) private var theme
  @Environment(\.colorScheme) private var colorScheme

  private let columns = [
    GridItem(.flexible()),
    GridItem(.flexible()),
  ]

  @ViewBuilder
  private var mainContent: some View {
    buildingsView
      .refreshable {
        send(.refreshBuildings)
      }
      .redacted(reason: (state.isLoading || state.buildings == nil) ? .placeholder : [])
      .toolbar {
        toolbarButtons(state: state)
      }
      .navigationTitle("Buildings")
    #if os(macOS)
      .searchable(text: bindings.searchText, prompt: "K17")
    #else
      .searchable(text: bindings.searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "K17")
    #endif
  }

  @ViewBuilder
  private var buildingsView: some View {
    
    /// Use `CampusBuildings.placeholder` on first load
    ///
    /// Otherwise we can just redact the existing buildings while updating.
    let buildings: CampusBuildings = {
      if let b = state.buildings {
        b
      } else {
        .placeholder
      }
    }()
    
    List {
      buildingsListSegment(for: .upper, label: "Upper Campus", buildings: buildings)
      buildingsListSegment(for: .middle, label: "Middle Campus", buildings: buildings)
      buildingsListSegment(for: .lower, label: "Lower Campus", buildings: buildings)
    }
/*
    if selectedView == ViewOrientation.List {
      List {
        buildingsListSegment(for: "Upper campus", from: buildingViewModel.displayedBuildings.upper)
        buildingsListSegment(for: "Middle campus", from: buildingViewModel.displayedBuildings.middle)
        buildingsListSegment(for: "Lower campus", from: buildingViewModel.displayedBuildings.lower)
      }
      .listRowInsets(EdgeInsets())
      .scrollContentBackground(.hidden)
      .background(theme.background.primary)
    } else {
      ScrollView {
        buildingsCardSegment(for: "Upper campus", from: buildingViewModel.displayedBuildings.upper)
        buildingsCardSegment(for: "Middle campus", from: buildingViewModel.displayedBuildings.middle)
        buildingsCardSegment(for: "Lower campus", from: buildingViewModel.displayedBuildings.lower)
      }
      // .padding(.horizontal)
      .background(theme.background.primary.opacity(BuildingsTabLayout.backgroundOpacity))
      .shadow(
        color: theme.label.primary.opacity(BuildingsTabLayout.cardShadowOpacity),
        radius: BuildingsTabLayout.cardShadowRadius)
    }
*/
  }
  
  @ViewBuilder
  private func toolbarButtons(state: BuildingsViewModel.State) -> some View {
    Group {
      Button {
        theme.toggleColorScheme(from: colorScheme)
      } label: {
        Image(systemName: colorScheme == .dark ? "sun.max.fill" : "moon.fill")
          .resizable()
          .frame(width: BuildingsTabLayout.toolbarViewToggleIconWidth, height: BuildingsTabLayout.toolbarIconHeight)
      }

      Menu {
        Button("Reverse", systemImage: "arrow.up.arrow.down") {
          send(.reverseSortOptions)
        }
        Button("Alphabetical", systemImage: "character") {
          send(.updateSortOptions(.alphabetical))
        }
        Button("Availability", systemImage: "calendar") {
          send(.updateSortOptions(.mostAvailable))
        }
      } label: {
        Image(systemName: "arrow.up.arrow.down")
          .resizable()
          .frame(width: BuildingsTabLayout.toolbarSortIconWidth, height: BuildingsTabLayout.toolbarIconHeight)
      }

      Button {
        send(.toggleDisplay)
      } label: {
        Image(systemName: state.display == .list ? "square.grid.2x2" : "list.bullet")
          .resizable()
          .frame(width: BuildingsTabLayout.toolbarViewToggleIconWidth, height: BuildingsTabLayout.toolbarIconHeight)
      }
    }
    .foregroundStyle(theme.accent.primary)
  }

}

// MARK: - BuildingsTabLayout

private enum BuildingsTabLayout {
  static let backgroundOpacity = 0.1
  static let cardGridHorizontalPadding: CGFloat = 16
  static let cardGridSpacing: CGFloat = 24
  static let cardShadowOpacity = 0.2
  static let cardShadowRadius: CGFloat = 5
  static let listRowVerticalPadding: CGFloat = 5
  static let sectionHeaderTopPadding: CGFloat = 10
  static let sectionLabelLeadingPadding: CGFloat = 10
  static let toolbarIconHeight: CGFloat = 20
  static let toolbarIconPadding: CGFloat = 5
  static let toolbarSortIconWidth: CGFloat = 25
  static let toolbarViewToggleIconWidth: CGFloat = 22
}

#Preview {
  BuildingsTabView(contentBuilder: .empty)
    .previewEnvironment()
}
