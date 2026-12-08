//
//  PreviewEnvironment.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 8/12/2026.
//

public import SwiftUI
import FreeroomsServices
public import FreeroomsViewModels
public import VISOR

public struct PreviewEnvironmentViewModifier<ContentBuilder: FreeroomsContentBuilderProtocol>: ViewModifier {
  private let services: ServiceGroup
  private let router: Router
  private let contentBuilder: ContentBuilder
  
  private let buildingsViewModelFactory: BuildingsViewModel.Factory
  private let bookingViewModelFactory: BookingViewModel.Factory
  
  public typealias Router = FreeroomsNavigationScene.Router
  
  public init(router: Router = .preview(), contentBuilder: ContentBuilder) {
    let services = ServiceGroup.preview(emulating: .production)
    
    buildingsViewModelFactory = .routed { (router: Router) in
      BuildingsViewModel(router: router, buildingService: services.buildingService)
    }
    
    bookingViewModelFactory = .routed { (router: Router) in
      BookingViewModel(router: router)
    }
    
    self.services = services
    self.router = router
    self.contentBuilder = contentBuilder
  }
  
  public func body(content: Content) -> some View {
    RouterHost(
      router: router,
      pushContent: contentBuilder.pushContent,
      sheetContent: contentBuilder.sheetContent,
      fullScreenContent: contentBuilder.fullScreenContent)
    {
      content
        .environment(buildingsViewModelFactory)
        .environment(bookingViewModelFactory)
        .environment(Theme.default)
    }
  }
}

extension View {
  
  /// Provides preview dependencies to a `View`
  public func previewEnvironment<C: FreeroomsContentBuilderProtocol>(
    router: Router<FreeroomsNavigationScene> = .preview(),
    contentBuilder: C = EmptyContentBuilder()
  ) -> some View {
    modifier(PreviewEnvironmentViewModifier<C>(router: router, contentBuilder: contentBuilder))
  }
}
