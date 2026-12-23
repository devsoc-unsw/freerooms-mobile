//
//  FreeroomsApp.swift
//  Freerooms
//
//  Created by Anh Nguyen on 1/4/2025.
//

import Apollo
import AppIntents
import Foundation
import FreeroomsServices
import FreeroomsViews
import OSLog
import SwiftData
import SwiftUI

// MARK: - FreeroomsApp

@main
struct FreeroomsApp: App {

  // MARK: Lifecycle

  init() {
    // UI setup
    Theme.prepare()
    // Defaults setup
    UserDefaults.standard.registerFreeroomsDefaults()
    
    // Check if we should use preview services
    let shouldUsePreview = UserDefaults.standard.usePreviewData
    
    // Create services
    func createProductionServices() -> ServiceGroup {
      return ServiceGroup.production()
    }

    let services = Self.signposter.withIntervalSignpost("[STARTUP] Creating Services") {
      if shouldUsePreview {
        if ServiceGroup.hasPreviewSupport {
          Self.logger.info("Using preview data.")
          return ServiceGroup.preview(emulating: .production)
        } else {
          Self.logger.info("Preview data is unavailable, using production instead.")
          return createProductionServices()
        }
      } else {
        return createProductionServices()
      }
    }

    self.services = services
  }

  // MARK: Internal

  static let signposter = OSSignposter(logger: Self.logger)
  static let logger = Logger(subsystem: "app.devsoc.Freerooms", category: "FreeroomsApp")

  let services: ServiceGroup

  var signposter: OSSignposter { Self.signposter }
  var logger: Logger { Self.logger }

  var body: some Scene {
    WindowGroup {
      ContentView(services: services)
        .defaultTheme()
    }
  }

}
