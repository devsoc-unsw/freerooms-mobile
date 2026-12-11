//
//  CachedImage.swift
//  CommonUI
//

import FreeroomsCompatability
public import SwiftUI

public struct CachedImage: View {

  // MARK: Lifecycle

  public init(
    name: String,
    bundle: Bundle,
    size: ImageSize = .medium,
    cache: ImageCache = .shared,
    fallbackName: String? = nil,
    fallbackBundle: Bundle? = nil)
  {
    self.name = name
    self.bundle = bundle
    self.size = size
    self.cache = cache
    self.fallbackName = fallbackName
    self.fallbackBundle = fallbackBundle ?? bundle
  }

  // MARK: Public

  public var body: some View {
    ZStack {
      if let resolved {
        Image(platformImage: resolved)
          .resizable()
      } else {
        Rectangle()
          .fill(.gray.opacity(Self.placeholderOpacity))
      }
    }
    .task(id: name) {
      resolved = await cache.getImage(named: name, in: bundle, size: size)
      if resolved == nil, let fallbackName {
        resolved = await cache.getImage(named: fallbackName, in: fallbackBundle, size: size)
      }
    }
  }

  // MARK: Private

  private static let placeholderOpacity = 0.15

  @State private var resolved: PlatformImage?

  private let name: String
  private let bundle: Bundle
  private let size: ImageSize
  private let cache: ImageCache
  private let fallbackName: String?
  private let fallbackBundle: Bundle

}
