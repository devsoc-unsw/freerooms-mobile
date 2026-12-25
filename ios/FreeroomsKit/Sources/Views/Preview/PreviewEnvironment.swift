//
//  PreviewEnvironment.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 8/12/2026.
//

public import SwiftUI
import FreeroomsModels
import FreeroomsServices
public import FreeroomsViewModels
public import VISOR

// MARK: - ViewModifier

#if FREEROOMS_INCLUDE_PREVIEW_DATA
private struct PreviewEnvironmentViewModifier<ContentBuilder: FreeroomsContentBuilding>: ViewModifier {
  private let services: ServiceGroup
  private let router: Router
  private let contentBuilder: ContentBuilder
  
  private let buildingsViewModelFactory: BuildingsViewModel.Factory
  private let buildingRoomsViewModelFactory: BuildingRoomsViewModel.Factory
  private let bookingViewModelFactory: BookingViewModel.Factory
  private let roomViewModelFactory: RoomViewModel.Factory
  
  typealias Router = FreeroomsNavigationScene.Router
  
  init(router: Router = .preview(), contentBuilder: ContentBuilder, delay: Duration?) {
    let services = ServiceGroup.preview(emulating: .production, delay: delay)
    
    buildingsViewModelFactory = .routed { (router: Router) in
      BuildingsViewModel(
        router: router,
        buildingService: services.buildingService
      )
    }
    
    buildingRoomsViewModelFactory = .routed { (router: Router) in
      BuildingRoomsViewModel(
        buildingId: Building.previewData[0].id,
        router: router,
        roomService: services.roomService
      )
    }
    
    bookingViewModelFactory = .routed { (router: Router) in
      BookingViewModel(
        router: router
      )
    }
    
    roomViewModelFactory = .routed { (router: Router) in
      RoomViewModel(
        roomId: Room.previewData[0].id,
        router: router,
        roomService: services.roomService
      )
    }
    
    self.services = services
    self.router = router
    self.contentBuilder = contentBuilder
    
    Theme.prepare()
  }
  
  func body(content: Content) -> some View {
    RouterHost(
      router: router,
      pushContent: contentBuilder.pushContent,
      sheetContent: contentBuilder.sheetContent,
      fullScreenContent: contentBuilder.fullScreenContent)
    {
      content
        .environment(buildingsViewModelFactory)
        .environment(buildingRoomsViewModelFactory)
        .environment(bookingViewModelFactory)
        .environment(roomViewModelFactory)
        .defaultTheme()
    }
  }
}
#endif // FREEROOMS_INCLUDE_PREVIEW_DATA

extension View {
  
  /// Provides preview dependencies to a `View`
  ///
  /// Use this modifier in order to provide `VISOR.ViewModel` factories, and provide a ``FreeroomsViews/Theme``.
  ///
  /// - Warning:
  ///   Do not use this modifier in shipping applications. Only use it for previews.
  public func previewEnvironment<C: FreeroomsContentBuilding>(
    router: Router<FreeroomsNavigationScene> = .preview(),
    contentBuilder: C = .empty,
    delay: Duration? = .seconds(1)
  ) -> some View {
#if FREEROOMS_INCLUDE_PREVIEW_DATA
    modifier(
      PreviewEnvironmentViewModifier<C>(
        router: router,
        contentBuilder: contentBuilder,
        delay: delay
      )
    )
#else
    // We use fatalError instead of @available(*, unavailable)
    // to not require wrapping all preview blocks with the conditional
    fatalError("Define FREEROOMS_INCLUDE_PREVIEW_DATA to enable preview support")
#endif
  }
}

#Preview {
  Text("Preview")
    .previewEnvironment()
}
