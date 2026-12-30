//
//  TabDescriptor.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 23/12/2026.
//

#warning("""
  FIXME: This should live in FreeroomsCompatability instead, move it back once linker issues are resolved
  The use of the .tabItem(_:) view modifier with .tag(_:) causes a linker failure, if defined in an external module.
  """)

public import SwiftUI

// MARK: - TabDescribing

/// A type that provides a `.tabItem(_:)` and `TabContent` representation for a tab
///
/// The primary use for this type is to erase the `Content` type for ``TabDescriptor``
public protocol TabDescribing<Value> {
  associatedtype Value: Hashable

  @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, visionOS 1.0, macCatalyst 13.0, *)
  associatedtype TabItemContent: SwiftUI::View

  @available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, macCatalyst 18.0, *)
  associatedtype TabContent: SwiftUI::TabContent<Value>

  /// Converts the descriptor into the legacy `.tabItem(_:) view`
  ///
  /// This is required for **iOS versions `13..<18`** and aligned releases.
  @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, visionOS 1.0, macCatalyst 13.0, *)
  func asTabItem() -> TabItemContent

  /// Converts the descriptor into the new `TabContent` representation
  ///
  /// This is recommended for **iOS versions `18...`** and aligned releases.
  /// Using this instead of ``asTabItem()`` also allows for customization and support for tab groups.
  @available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, macCatalyst 18.0, *)
  func asTab() -> TabContent
}

// MARK: - TabDescriptor

/// A description of a tab
///
/// Use this type to describe root tabs, and then use either ``asTabItem()``
/// or ``asTab()`` depending on OS version.
public struct TabDescriptor<Value: Hashable, Content: View>: TabDescribing {

  // MARK: Lifecycle

  /// Creates a new descriptor
  ///
  /// - Parameters:
  ///   - title: The title to give the tab
  ///   - persistentIdentifier: The customization identifier for the tab. Must be stable between releases.
  ///   - systemImage: The image for the tab
  ///   - value: The value that the tab represents
  ///   - content: The tab content
  public init(
    title: String,
    persistentIdentifier: String,
    systemImage: String,
    value: Value,
    @ViewBuilder content: () -> Content)
  {
    self.title = title
    self.systemImage = systemImage
    self.value = value
    self.persistentIdentifier = persistentIdentifier
    self.content = content()
  }

  // MARK: Public

  @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, visionOS 1.0, macCatalyst 13.0, *)
  public func asTabItem() -> some SwiftUI::View {
    content
      .tabItem { Label(title, systemImage: systemImage) }
      .tag(value)
  }

  @available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, macCatalyst 18.0, *)
  public func asTab() -> some SwiftUI::TabContent<Value> {
    Tab(title, systemImage: systemImage, value: value) { content }
      .customizationID(persistentIdentifier)
  }

  // MARK: Private

  private let title: String
  private let persistentIdentifier: String
  private let systemImage: String
  private let value: Value
  private let content: Content

}
