//
//  PlatformImage.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 12/12/2026.
//

#if canImport(UIKit)
public import UIKit
#elseif canImport(AppKit)
public import AppKit
#else
#error("Unsuppored platform")
#endif

public import Foundation
public import CoreGraphics
public import SwiftUI
import ImageIO
import OSLog

#if canImport(UIKit)
/// The legacy framework image type for the current platform
public typealias PlatformImage = UIImage
#else
/// The legacy framework image type for the current platform
public typealias PlatformImage = NSImage
#endif

private let logger = Logger(subsystem: "app.devsoc.Freerooms.Compatability", category: "Images")

// MARK: - Loading Images

extension PlatformImage {
  
  /// Attempts to load the named image from a bundle.
  ///
  /// This method is designed for compatability between `AppKit.NSImage` and `UIKit.UIImage`.
  /// The existing initializer signature was not used, as it takes in a `UIKit.UITraitCollection`.
  ///
  /// - Parameters:
  ///   - bundle: The `Bundle` to load from
  ///   - name: The name to look for
  public static func loadImage(
    in bundle: Bundle,
    withName name: String
  ) -> PlatformImage? {
    #if canImport(UIKit)
    // UIKit already has an initializer for this
    return UIImage(named: name, in: bundle, compatibleWith: nil)
    #else
    // Otherwise we ask the bundle for the image
    return bundle.image(forResource: name)
    #endif
  }
  
}

extension Image {
  
  /// Creates a `SwiftUI.Image` from the corresponding platform image type
  ///
  /// On macOS, this is an `AppKit.NSImage`. On other platforms this is an `UIKit.UIImage`.
  public init(platformImage: PlatformImage) {
    #if canImport(UIKit)
    self.init(uiImage: platformImage)
    #else
    self.init(nsImage: platformImage)
    #endif
  }
  
}

// MARK: - Generating Thumbnails

extension CGImageSource {
  
  fileprivate func createThumbnail(maxPixelSize: Int) -> CGImage? {
    
    // Thumbnail options
    // https://developer.apple.com/videos/play/wwdc2018/416?time=1411
    let options = [
      kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
      kCGImageSourceCreateThumbnailFromImageAlways: true,
    ] as CFDictionary
    
    // Return the created image
    return CGImageSourceCreateThumbnailAtIndex(self, 0, options)
  }
  
}

extension CGImage {
  
  public static func createThumbnailSync(from url: URL, maxPixelSize: Int) -> CGImage? {
    
    // Make sure we can create the image source
    // - Creation can fail when the image does not exist
    guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
      logger.error("Failed to create image source for image at \(url.path). The image may not exist, or is not valid/supported.")
      return nil
    }
  
    // Create the thumbnail if possible
    let image = imageSource.createThumbnail(maxPixelSize: maxPixelSize)
    
    // Log image generation failures
    if image == nil { logger.error("Failed to create thumbnail for image at \(url.path).") }
    
    return image
  }
  
  @concurrent
  public static func createThumbnail(from url: URL, maxPixelSize: Int) async -> CGImage? {
    return createThumbnailSync(from: url, maxPixelSize: maxPixelSize)
  }
  
  public static func createThumbnailSync(from data: Data, maxPixelSize: Int) -> CGImage? {
    
    // Make sure we can create the image source
    // - Creation can fail when the data is invalid
    guard let imageSource = CGImageSourceCreateWithData(data as CFData, nil) else {
      logger.error("Failed to create image source for data.")
      return nil
    }
    
    // Create the thumbnail if possible
    let image = imageSource.createThumbnail(maxPixelSize: maxPixelSize)
    
    // Log image generation failures
    if image == nil { logger.error("Failed to create thumbnail for data.") }
    
    return image
  }
  
  @concurrent
  public static func createThumbnail(from data: Data, maxPixelSize: Int) async -> CGImage? {
    return createThumbnailSync(from: data, maxPixelSize: maxPixelSize)
  }
  
}

extension PlatformImage {
  
  public func createThumbnailSync(maxPixelSize: Int) -> PlatformImage? {
    #if canImport(AppKit)
    // FIXME: This causes a lot of transient memory growth
    guard let data = tiffRepresentation else {
      logger.error("Image could not be converted to TIFF data, which is required to create a thumbnail.")
      return nil
    }
    guard let image = CGImage.createThumbnailSync(from: data, maxPixelSize: maxPixelSize) else { return nil }
    return NSImage(cgImage: image, size: .zero)
    #else
    
    // Calculate the size for the new image manually
    let dblMaxPixelSize = Double(maxPixelSize)
    let aspectRatio = size.width / size.height
    let thumbnailSize: CGSize =
      if aspectRatio > 1 {
        CGSize(width: dblMaxPixelSize, height: dblMaxPixelSize / aspectRatio)
      } else {
        CGSize(width: dblMaxPixelSize * aspectRatio, height: dblMaxPixelSize)
      }
    
    // Create the thumbnail
    return preparingThumbnail(of: thumbnailSize)
    #endif
  }
  
  @concurrent
  public func createThumbnail(maxPixelSize: Int) async -> PlatformImage? {
    return createThumbnailSync(maxPixelSize: maxPixelSize)
  }
  
  public static func createThumbnailSync(from url: URL, maxPixelSize: Int) -> PlatformImage? {
    guard let image = CGImage.createThumbnailSync(from: url, maxPixelSize: maxPixelSize) else { return nil }
    #if canImport(UIKit)
    return UIImage(cgImage: image)
    #else
    return NSImage(cgImage: image, size: .zero)
    #endif
  }
  
  @concurrent
  public static func createThumbnail(from url: URL, maxPixelSize: Int) async -> PlatformImage? {
    return createThumbnailSync(from: url, maxPixelSize: maxPixelSize)
  }
  
  public static func createThumbnailSync(from data: Data, maxPixelSize: Int) -> PlatformImage? {
    guard let image = CGImage.createThumbnailSync(from: data, maxPixelSize: maxPixelSize) else { return nil }
    #if canImport(UIKit)
    return UIImage(cgImage: image)
    #else
    return NSImage(cgImage: image, size: .zero)
    #endif
  }
  
  @concurrent
  public static func createThumbnail(from data: Data, maxPixelSize: Int) async -> PlatformImage? {
    return createThumbnailSync(from: data, maxPixelSize: maxPixelSize)
  }
  
}

