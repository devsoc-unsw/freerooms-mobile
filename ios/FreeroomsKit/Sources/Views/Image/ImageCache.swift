//
//  ImageCache.swift
//  CommonUI
//

#if canImport(UIKit)
public import UIKit
#elseif canImport(AppKit)
public import AppKit
#else
#error("Unsupported platform")
#endif

public import FreeroomsCompatability
import OSLog

// MARK: - ImageCache

/// A shared image cache that stores downsampled thumbnails in an `NSCache`.
///
/// ## Why this exists
///
/// `UIImage(named:)` loads the full-resolution image and caches it in a
/// system cache that doesn't release easily. A 2000x1500 photo decompresses
/// into ~12 MB of bitmap memory. With ~270 bundled photos, scrolling through
/// lists can balloon memory quickly.
///
/// `ImageCache` solves this by:
/// 1. Downsampling to the display size via `preparingThumbnail(of:)` (~480 KB at `.medium`)
/// 2. Storing the small thumbnail in an `NSCache` with configurable limits
///
/// ## Architecture
///
///     View layer (CachedImage)
///         |
///         +-- body: sync lookup via image(named:in:size:)
///                   -> cache hit: instant return from NSCache
///                   -> cache miss: UIImage(named:) + preparingThumbnail(of:)
///                      -> store in NSCache with byte cost
///                      -> return thumbnail
///
/// ## Cache key format
///
/// Keys are `"<imageName>-<pixelSize>"` (e.g. `"K-J17-201-400"`), so the same
/// image at different sizes gets separate cache entries without collisions.
///
/// ## Memory budget
///
/// Default limits via `CacheConfig.default`: 50 items / 50 MB.
/// Approximate per-thumbnail costs (uncompressed bitmap: width × height × 4 bytes/pixel,
/// independent of source format — JPEG, HEIC, etc. decompress to the same bitmap size):
/// - `.small` (200px):  ~120 KB
/// - `.medium` (400px): ~480 KB
/// - `.large` (1000px): ~3 MB
///
/// 50 MB holds ~100 medium thumbnails — enough to scroll through the full
/// buildings list AND a building's room list without evictions. `NSCache`
/// also purges automatically under system memory pressure.
public final class ImageCache: Sendable {

  // MARK: Lifecycle

  /// Creates a cache with the given configuration.
  ///
  /// - Parameter config: Cache limits. Defaults to `CacheConfig.default`.
  init(config: CacheConfig = .default) {
    cache.countLimit = config.maxItemCount
    cache.totalCostLimit = config.maxByteCount
  }

  // MARK: Public

  /// Shared singleton using `CacheConfig.default` limits (50 items / 50 MB).
  public static let shared = ImageCache()

  /// Loads an image from the asset catalog, downsamples it, and caches the result.
  ///
  /// On cache hit, returns the cached thumbnail immediately.
  /// On cache miss, loads via `UIImage(named:)`, downsamples with
  /// `preparingThumbnail(of:)`, stores the result, and returns it.
  /// Falls back to the original image if thumbnail creation fails.
  ///
  /// - Warning:
  ///   This method may create thumbmails on the calling actor.
  ///   Make sure not to call this method on the `MainActor`.
  ///   To create images in the background, use
  ///   ``getImage(named:in:size:)`` instead.
  ///
  /// - Important:
  ///   The prefix `"placeholder-"` is meaningful to the image cache.
  ///   When this prefix is used, ``image(named:in:size:)`` will always return `nil`
  ///   and will not attempt image lookup.
  ///
  /// - Parameters:
  ///   - name: The asset name in the catalog (e.g. `"K-J17-201"`).
  ///   - bundle: The resource bundle containing the asset catalog (e.g. `.module`).
  ///   - size: The target `ImageSize`. Defaults to `.medium` (400px).
  /// - Returns: A downsampled `UIImage`, or `nil` if the asset wasn't found.
  public func image(
    named name: String,
    in bundle: Bundle,
    size: ImageSize = .medium)
    -> PlatformImage?
  {
    guard !_isPlaceholder(key: name) else { return nil }
    let key = _key(for: name, size: size)
    if let image = cache.object(forKey: key) {
      return image
    }
    return _generateThumbnail(for: name, in: bundle, size: size, key: key)
  }

  /// Gets an image matcing the provided size
  ///
  /// If a matching image is found in the cache, it is returned immediately
  /// without suspending.
  ///
  /// Otherwise, the thumbnail is generated in the background
  /// and the resulting thumbnail is cached. The function suspends
  /// until the thumbnail is generated.
  ///
  /// > ``image(named:in:size:)``
  /// > for sync function.
  public func getImage(
    named name: String,
    in bundle: Bundle,
    size: ImageSize = .medium)
    async -> PlatformImage?
  {
    guard !_isPlaceholder(key: name) else { return nil }
    let key = _key(for: name, size: size)
    if let image = cache.object(forKey: key) {
      return image
    }
    logger.trace("Cache miss for \(name, privacy: .public), size: \(size.rawValue, privacy: .public). Generating thumbnail...")
    return await _generateThumbnailConcurrently(
      for: name, in: bundle, size: size, key: key.copy() as! NSString)
  }

  /// Removes all cached thumbnails.
  ///
  /// Useful for debugging or a "clear cache" setting. Under normal operation,
  /// `NSCache` handles eviction automatically under memory pressure.
  public func clearCache() {
    cache.removeAllObjects()
  }

  // MARK: Private
  
  private static let logger = Logger(subsystem: "app.devsoc.FreeroomsKit.Views", category: "ImageCache")
  private var logger: Logger { Self.logger }

  /// `NSCache` is thread safe as long as the key and value types are `Sendable`
  ///
  /// Since `NSString` and `UIImage` are thread safe (and `Sendable`), `NSCache` is also thread safe.
  @safe nonisolated(unsafe)
  private let cache = NSCache<NSString, PlatformImage>()

  private func _key(for name: String, size: ImageSize) -> NSString {
    let maxPixelSize = size.rawValue
    return "\(name)-\(Int(maxPixelSize))" as NSString
  }

  private func _generateThumbnail(
    for name: String,
    in bundle: Bundle,
    size: ImageSize,
    key: NSString)
    -> PlatformImage?
  {
    guard let image = PlatformImage.loadImage(in: bundle, withName: name) else {
      logger.error("Failed to find image named \(name) in bundle: \(bundle)")
      return nil
    }
    guard let thumbnail = image.createThumbnailSync(maxPixelSize: size.rawValue) else {
      logger.error("Failed to create thumbnail for image named \(name) in bundle: \(bundle)")
      return nil
    }
    // Worst-case byte cost if image was a square
    let cost = size.rawValue * size.rawValue * 4
    cache.setObject(thumbnail, forKey: key, cost: cost)
    return thumbnail
  }

  @concurrent
  private func _generateThumbnailConcurrently(
    for name: String,
    in bundle: Bundle,
    size: ImageSize,
    key: NSString)
    async -> PlatformImage?
  {
    _generateThumbnail(for: name, in: bundle, size: size, key: key)
  }
  
  private func _isPlaceholder(key: String) -> Bool {
    return key.starts(with: "placeholder-")
  }

}
