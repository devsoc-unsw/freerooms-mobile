//
//  UserDefaults+Configuration.swift
//  Freerooms
//
//  Created by Matthew Yuen on 20/12/2026.
//

import Foundation

extension UserDefaults {

  /// Freerooms-specific `UserDefaults` keys
  ///
  /// To add a new `UserDefaults` key:
  ///
  ///   1. Create a new property in the ``FreeroomsKey`` namespace, and name it the same as the key.
  ///   2. Add a `@objc dynamic` convenience accessor as an extension to `UserDefaults`, making sure it is named the same as the key.
  ///   3. Register the default value of the key in ``Foundation/UserDefaults/registerFreeroomsDefaults()``
  ///
  /// Aftewards, you can access the value through the added convenience accessor.
  ///
  /// - Important:
  ///   Make sure the key and property share the same name, and is marked `@objc dynamic`.
  ///   Otherwise [**Key Value Observing (KVO)**](https://developer.apple.com/documentation/swift/using-key-value-observing-in-swift)
  ///   may not work properly.
  ///
  ///   For more information, see [Stop prefixing your UserDefaults keys](https://www.jessesquires.com/blog/2023/07/17/stop-prefixing-userdefaults-keys/).
  ///
  /// - Note:
  ///   Using `UserDefaults` in the way reduces the chance of programmer errors and typos,
  ///   and fully supports `KVO`.
  ///
  /// Example of adding a new key:
  /// ```swift
  /// extension UserDefaults {
  ///   enum FreeroomsKey {
  ///     // ...
  ///     static let message = "message"
  ///     // ...
  ///   }
  ///
  ///   // ...
  ///   @objc dynamic var message: String? {
  ///     get { string(forKey: FreeroomsKey.message) }
  ///     set { setValue(newValue, forKey: FreeroomsKey.message) }
  ///   }
  ///   // ...
  ///
  ///   func registerFreeroomsDefaults() {
  ///     register(defaults: [
  ///       // ...
  ///       FreeroomsKey.message: "hello, world",
  ///       // ...
  ///     ])
  ///   }
  /// }
  /// ```
  enum FreeroomsKey {
    static let usePreviewData = "usePreviewData"
  }

  /// Whether to use local preview data or the production endpoints
  @objc
  dynamic var usePreviewData: Bool {
    get { bool(forKey: FreeroomsKey.usePreviewData) }
    set { setValue(newValue, forKey: FreeroomsKey.usePreviewData) }
  }

  /// Register freerooms defaults default values
  ///
  /// Call this function early in the application lifecycle, like in ``/Freerooms/FreeroomsApp/init()``.
  /// ```swift
  /// UserDefaults.standard.registerFreeroomsDefaults()
  /// ```
  func registerFreeroomsDefaults() {
    register(defaults: [
      FreeroomsKey.usePreviewData: false,
    ])
  }

}
