//
//  UserDefaults+Configuration.swift
//  Freerooms
//
//  Created by Matthew Yuen on 20/12/2026.
//

import Foundation

extension UserDefaults {
  
  struct FreeroomsKey: RawRepresentable {
    let rawValue: String
    
    init(_ key: String) {
      self.rawValue = key
    }
    
    init(rawValue: String) {
      self.init(rawValue)
    }
    
    static let usePreviewData = FreeroomsKey("app.devsoc.freerooms.usePreviewData")
  }
  
  /// Whether to use local preview data or the production endpoints
  @objc dynamic var usePreviewData: Bool {
    get { bool(forKey: FreeroomsKey.usePreviewData.rawValue) }
    set { setValue(newValue, forKey: FreeroomsKey.usePreviewData.rawValue) }
  }
  
  /// Register freerooms defaults default values
  ///
  /// Call this function early in the application lifecycle, like in ``FreeroomsApp/init``.
  static func registerFreeroomsDefaults() {
    UserDefaults.standard.register(defaults: [
      FreeroomsKey.usePreviewData.rawValue: false
    ])
  }
  
}
