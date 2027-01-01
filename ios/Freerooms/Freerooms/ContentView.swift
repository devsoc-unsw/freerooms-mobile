//
//  ContentView.swift
//  Freerooms
//
//  Created by Anh Nguyen on 1/4/2025.
//

import FreeroomsCompatability
import FreeroomsModels
import FreeroomsServices
import FreeroomsViewModels
import FreeroomsViews
import OSLog
import SwiftUI
import VISOR
import VISORObservation

/// The root view for the application
///
/// There should only be one ``ContentView`` per `Scene`.
/// This `View` manages dependencies like services and routers.
/// There can be multiple ``ContentView``s per application.
struct ContentView: View {

  // MARK: Lifecycle

  init(services: ServiceGroup) {
    // MARK: ViewModel Factory setup

    buildingViewModelFactory = .routed { (router: Scene.Router) in
      BuildingsViewModel(
        router: router,
        buildingService: services.buildingService)
    }

    bookingViewModelFactory = .routed { (router: Scene.Router) in
      BookingViewModel(router: router)
    }

    self.services = services
  }

  // MARK: Internal

  let services: ServiceGroup

  // MARK: ViewModel Factories

  let buildingViewModelFactory: BuildingsViewModel.Factory
  let bookingViewModelFactory: BookingViewModel.Factory

  var body: some View {
    RouterHost(
      router: router,
      pushContent: pushContent(for:),
      sheetContent: sheetContent(for:),
      fullScreenContent: fullScreenContent(for:))
    {
      if #available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, macCatalyst 18.0, *) {
        tabContent
      } else {
        legacyTabContent
      }
    }
    .environment(bookingViewModelFactory)
    .environment(buildingViewModelFactory)
  }

  // MARK: Private

  // MARK: Content Handlers

  private typealias Scene = FreeroomsNavigationScene

  @State private var router = FreeroomsNavigationScene.Router(
    logger: Logger(subsystem: "app.devsoc.Freerooms", category: "Router"))

  // MARK: Tab Content

  private var buildingsTab: some TabDescribing<Scene.Root?> {
    TabDescriptor(
      title: "Buildings",
      persistentIdentifier: "app.devsoc.Freerooms.buildings",
      systemImage: "building",
      value: .buildings)
    {
      BuildingsTabView(contentBuilder: contentBuilder)
    }
  }

  private var mapTab: some TabDescribing<Scene.Root?> {
    TabDescriptor(
      title: "Map",
      persistentIdentifier: "app.devsoc.Freerooms.map",
      systemImage: "map",
      value: .map)
    {
      Text("Map")
    }
  }

  private var roomsTab: some TabDescribing<Scene.Root?> {
    TabDescriptor(
      title: "Rooms",
      persistentIdentifier: "app.devsoc.Freerooms.rooms",
      systemImage: router.selectedRoot == .rooms
        ? "door.left.hand.open"
        : "door.left.hand.closed",
      value: .rooms)
    {
      Text("Rooms")
    }
  }

  private var bookingsTab: some TabDescribing<Scene.Root?> {
    TabDescriptor(
      title: "Bookings",
      persistentIdentifier: "app.devsoc.Freerooms.bookings",
      systemImage: "book.pages",
      value: .bookings)
    {
      Text("Bookings")
    }
  }

  @available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, macCatalyst 18.0, *)
  private var tabContent: some View {
    TabView(selection: $router.selectedRoot) {
      buildingsTab.asTab()
      mapTab.asTab()
      roomsTab.asTab()
      bookingsTab.asTab()
    }
    .tabViewStyle(.sidebarAdaptable)
  }

  private var legacyTabContent: some View {
    TabView(selection: $router.selectedRoot) {
      buildingsTab.asTabItem()
      mapTab.asTabItem()
      roomsTab.asTabItem()
      bookingsTab.asTabItem()
    }
  }

  private var contentBuilder: some FreeroomsContentBuilding {
    FreeroomsContentBuilder(
      pushContent: pushContent(for:),
      sheetContent: sheetContent(for:),
      fullScreenContent: fullScreenContent(for:))
  }

  @ViewBuilder
  private func pushContent(for push: Scene.Push) -> some View {
    switch push {
    case .building(id: let id, name: let name):
      BuildingRoomsListView(buildingName: name)
        .environment(BuildingRoomsViewModel.Factory.routed { (router: Scene.Router) in
          BuildingRoomsViewModel(
            buildingId: id,
            router: router,
            roomService: services.roomService)
        })
        .navigationTitle(name)

    case .room(id: let id, name: _):
      RoomDetailsView(roomId: id)
        .environment(RoomViewModel.Factory.routed { (router: Scene.Router) in
          RoomViewModel(
            roomId: id,
            router: router,
            roomService: services.roomService)
        })

    case .booking:
      Text(String(reflecting: push))
    }
  }

  @ViewBuilder
  private func sheetContent(for sheet: Scene.Sheet) -> some View {
    Text(String(reflecting: sheet))
  }

  @ViewBuilder
  private func fullScreenContent(for fullScreen: Scene.FullScreen) -> some View {
    Text(String(reflecting: fullScreen))
  }

}

#Preview {
  ContentView(services: .preview())
    .defaultTheme()
}
