//
//  Logging.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 13/12/2026.
//

/// Creates an object description suitable for logging
///
/// For a class named `Interactor`:
/// ```
/// <Interactor: 0x10ac5a920>
/// ```
///
/// This attempts to match the object format for apple framework objects.
/// When logging, use the `OSLogPrivacy.public` option, as it doesn't contain sensitive user data.
/// ```swift
/// logger.debug("\(objectLogString(self), privacy: .public): Began work")
/// ```
public func objectLogString<T: AnyObject>(_ object: T) -> String {
  let address     = unsafe UInt(bitPattern: Unmanaged.passUnretained(object).toOpaque())
  let className   = String(describing: T.self)
  return "<\(className): 0x\(String(address, radix: 16))>"
}
