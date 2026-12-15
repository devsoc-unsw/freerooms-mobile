//
//  CFSupport.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 15/12/2026.
//

public import CoreFoundation

// MARK: - Error Handling

extension CFError {
  
  /// Captures the error if a `CF` operation fails, and rethrows the `CFError`
  ///
  /// This is a convenience method to wrap calls to Core Foundation functions that take an error by out parameter.
  /// This function automatically checks if the operation succeeded and throws the error if it fails.
  ///
  /// ```swift
  /// try unsafe CFError.captureAndThrowError { errorPtr in
  ///   unsafe CTFontManagerRegisterFontsForURL(url as CFURL, .process, errorPtr)
  /// }
  /// ```
  ///
  /// For more information about `CoreFoundation` memory management, see [Memory Management Programming Guide for Core Foundation](https://developer.apple.com/library/archive/documentation/CoreFoundation/Conceptual/CFMemoryMgmt/CFMemoryMgmt.html#//apple_ref/doc/uid/10000127-SW1).
  ///
  /// - Warning:
  ///   **DO NOT** escape the `errorPtr` in `operation`. Otherwise, the behaviour is undefined.
  ///
  /// - Precondition:
  ///   When the operation fails (`operation` returns `false`), `errorPtr` is populated with a `CFError`.
  ///   Similarly if `operation` returns `true`, `errorPtr` **must not** be populated.
  ///
  /// - Parameters:
  ///   - operation: The operation to execute.
  ///     Pass the provided `errorPtr` to the `error` parameter in the function.
  ///
  /// - Throws:
  ///   The error in `operation` if `operation` returns `false`.
  @unsafe
  public static func captureAndThrowError(
    _ operation: (_ errorPtr: UnsafeMutablePointer<Unmanaged<CFError>?>) -> Bool
  ) throws(CFError) {
    var errorPtr: Unmanaged<CFError>? = nil
    
    /// Check if the operation failed.
    guard unsafe !operation(&errorPtr) else {
      unsafe precondition(errorPtr == nil, "Operation succeeded but errorPtr is not nil")
      return
    }
    
    /// Make sure that the error pointer was populated when the operation failed
    guard let error = unsafe errorPtr?.takeRetainedValue() else {
      preconditionFailure("Operation failed but error was not populated")
    }
    
    throw error
  }
  
}
