//
//  ServiceConfiguration.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 28/12/2026.
//

/// A set of `TaskLocal` values to configure service behavior
///
/// To use `TaskLocal`s to configure service behaviour:
/// ```swift
/// try await ServiceConfiguration.$allCache.withValue(false) {
///   // Within this block, services are not allowed to use cached values
///   try await roomService.fetchRoomRating(forRoomWithId: roomId)
/// }
/// ```
public enum ServiceConfiguration {
  
  /// Whether to allow services and loaders to use cached values
  ///
  /// The default value is `true`. Set this to `false` before calling service methods to force
  /// refetching from the server.
  @TaskLocal
  public static var allowCache: Bool = true
}
