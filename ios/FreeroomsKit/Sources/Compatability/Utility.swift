//
//  Utility.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 18/12/2026.
//

// MARK: - SharedBox

/// A generic object wrapper around a value `T`
///
/// This is intended to be used with `Foundation` APIs like `NSCache` that require object types.
/// ```swift
/// let stringsCache = NSCache<NSString, SharedBox<[String]>>()
/// ```
public final class SharedBox<T: ~Copyable> {
  
  /// The wrapped value
  public let value: T
  
  /// Create a new ``SharedBox`` by taking ownership of an existing value
  ///
  /// - Parameters:
  ///   - value: The value to consume
  public init(value: consuming T) {
    self.value = value
  }
  
}

extension SharedBox: Sendable where T: Sendable {}

extension SharedBox: Equatable where T: Equatable {
  public static func == (lhs: SharedBox<T>, rhs: SharedBox<T>) -> Bool {
    lhs.value == rhs.value
  }
}

extension SharedBox: Hashable where T: Hashable {
  public func hash(into hasher: inout Hasher) {
    value.hash(into: &hasher)
  }
}
