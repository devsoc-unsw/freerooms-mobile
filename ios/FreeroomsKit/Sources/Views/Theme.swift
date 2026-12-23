//
//  Theme.swift
//  CommonUI
//
//  Created by Anh Nguyen on 13/6/2025.
//

#if canImport(UIKit)
public import UIKit
#elseif canImport(AppKit)
public import AppKit
#else
#error("Unsupported platform")
#endif

import CoreGraphics
import CoreText
import Observation
public import SwiftUI
import FreeroomsCompatability
import OSLog

// MARK: - Theme

@Observable
public final class Theme: Sendable {

  // MARK: Lifecycle

  private init() { }

  // MARK: Public

  public struct Accent: Sendable {
    public let primary = Color("AccentPrimary", bundle: .module)
    public let secondary = Color("AccentSecondary", bundle: .module)
    public let tertiary = Color("AccentTertiary", bundle: .module)
    public let quaternary = Color("AccentQuarternary", bundle: .module)
  }

  public struct Label: Sendable  {
    public let primary = Color("LabelPrimary", bundle: .module)
    public let secondary = Color("LabelSecondary", bundle: .module)
    public let tertiary = Color("LabelTertiary", bundle: .module)
    public let quaternary = Color("LabelQuarternary", bundle: .module)
  }

  public struct Background: Sendable  {
    public let primary = Color("BackgroundPrimary", bundle: .module)
    public let secondary = Color("BackgroundSecondary", bundle: .module)
  }

  public struct ListColors: Sendable  {
    public let red = Color("Red", bundle: .module)
    public let redBackground = Color("RedBackground", bundle: .module)
    public let green = Color("Green", bundle: .module)
    public let greenBackground = Color("GreenBackground", bundle: .module)
    public let gray = Color("Gray", bundle: .module)
    public let grayBackground = Color("GrayBackground", bundle: .module)
    public let yellow = Color("Yellow", bundle: .module)
    public let yellowBackground = Color("YellowBackground", bundle: .module)
  }

  /// Colors resolve dynamically from the asset catalog based on the app's active appearance.
  public static let `default` = Theme()

  public let accent = Accent()
  public let label = Label()
  public let background = Background()
  public let toolbar = Color("Toolbar", bundle: .module)
  public let yellow = Color("Yellow", bundle: .module)
  public let white = Color("White", bundle: .module)
  public let black = Color("Black", bundle: .module)
  public let list = ListColors()
  
  @MainActor
  public var preferredColorScheme: ColorScheme?
  
  private static let logger = Logger(
    subsystem: "app.devsoc.FreeroomsKit.Views",
    category: "Theme")
  
  /// Prepares the current application or extension with the Freerooms theme
  ///
  /// Call this function early in the application/extension lifecycle, such as the `init` method of the application.
  @MainActor
  public static func prepare() {
    let fontName = String.ttCommonsPro
    do {
      try Theme.registerFont(named: fontName)
      setFontOnToolbars(fontName)
    } catch {
      logger.fault("Failed to register font \(fontName): \(error)")
    }
    #if canImport(UIKit)
    UIBarButtonItem.appearance(whenContainedInInstancesOf: [UISearchBar.self]).tintColor = UIColor(Theme.default.accent.primary)
    #endif
  }

  /// Registers the specified font with the provided `name`
  ///
  /// This function looks for the font in the current bundle (`Bundle.module`).
  /// It assume a file extension of `.ttf`.
  ///
  /// - Parameters:
  ///   - name: The name of the font to register
  ///
  /// - Throws:
  ///   ``Error/failedToFindFont(name:bundle:)`` If the font was not found in the bundle
  /// - Throws:
  ///   ``Error/failedToLoadFont(name:bundle:error:)`` if the font was found but could not
  ///   be loaded.
  public static func registerFont(named name: String) throws {
    let bundle = Bundle.module
    guard let fontURL = bundle.url(forResource: name, withExtension: "ttf") else {
      throw Error.failedToFindFont(name: name, bundle: bundle)
    }
    do throws(CFError) {
      try unsafe CFError.captureAndThrow { errorPtr in
        unsafe CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, errorPtr)
      }
    } catch {
      throw Error.failedToLoadFont(name: name, bundle: bundle, error: error)
    }
  }

  /// Toggles the color scheme from the current scheme.
  @MainActor
  public func toggleColorScheme(from currentScheme: ColorScheme) {
    preferredColorScheme = currentScheme == .light ? .dark : .light
  }

}

extension String {
  public static var ttCommonsPro: Self {
    "TT Commons Pro Trial Variable"
  }
}



/// This cannot be called directly in preview, but you may call it in a view initialiser if it is required for correct preview
@MainActor
private func setFontOnToolbars(_ font: String) {
  #if canImport(UIKit)
  setFontOnNavigationBarLargeTitle(font)
  setFontOnNavigationBarTitle(font)
  setFontOnTabBar(font)
  #endif
}

#if canImport(UIKit)
@MainActor
private func setFontOnNavigationBarLargeTitle(_ font: String) {
  let largeTitlePointSize = UIFont.preferredFont(forTextStyle: .largeTitle).pointSize
  var largeTitleFont = UIFont(name: font, size: largeTitlePointSize)
  if let largeTitleBoldFontDescriptor = largeTitleFont?.fontDescriptor.withSymbolicTraits(.traitBold) {
    largeTitleFont = UIFont(descriptor: largeTitleBoldFontDescriptor, size: largeTitlePointSize) // Make it bold
  }
  let largeTitleTextAttributes = [
    NSAttributedString.Key.font: largeTitleFont as Any,
    NSAttributedString.Key.foregroundColor: UIColor(Theme.default.label.primary),
  ]
  UINavigationBar.appearance().largeTitleTextAttributes = largeTitleTextAttributes
}

@MainActor
private func setFontOnNavigationBarTitle(_ font: String) {
  let titlePointSize = UIFont.preferredFont(forTextStyle: .body).pointSize
  var titleFont = UIFont(name: font, size: titlePointSize)
  if let titleBoldFontDescriptor = titleFont?.fontDescriptor.withSymbolicTraits(.traitBold) {
    titleFont = UIFont(descriptor: titleBoldFontDescriptor, size: titlePointSize) // Make it bold
  }
  let titleTextAttributes = [
    NSAttributedString.Key.font: titleFont as Any,
    NSAttributedString.Key.foregroundColor: UIColor(Theme.default.label.primary),
  ]
  UINavigationBar.appearance().titleTextAttributes = titleTextAttributes
}

@MainActor
private func setFontOnTabBar(_ font: String) {
  UITabBarItem.appearance().setTitleTextAttributes(
    [.font: UIFont(name: font, size: UIFont.preferredFont(forTextStyle: .caption2).pointSize) as Any],
    for: .normal)
}

#endif

// MARK: - DefaultThemeViewModifier

private struct DefaultThemeViewModifier: ViewModifier {
  func body(content: Content) -> some View {
    // TODO: Find out why we can't just use AccentColor instead
    content
      .tint(Theme.default.accent.primary)
      .environment(Theme.default)
      .preferredColorScheme(Theme.default.preferredColorScheme)
      .environment(\.font, Font.custom(.ttCommonsPro, size: 14))
  }
}

extension View {
  /// Adds default theming for previews.
  public func defaultTheme() -> some View {
    modifier(DefaultThemeViewModifier())
  }
}

// MARK: - Errors

extension Theme {
  
  /// ``Theme`` errors
  public enum Error: Swift.Error, LocalizedError {
    /// The requested font was not found in the specified bundle
    case failedToFindFont(name: String, bundle: Bundle)
    /// The requested font could not be loaded from the specified bundle
    case failedToLoadFont(name: String, bundle: Bundle, error: any Swift.Error)
    
    public var errorDescription: String? {
      switch self {
      case .failedToFindFont(name: let name, bundle: let bundle):
        "Failed to find font named \(name) in bundle: \(bundle)"
      case .failedToLoadFont(name: let name, bundle: let bundle, error: let error):
        "Failed to load font named \(name) in bundle \(bundle): \(error)"
      }
    }
  }
  
}
