//
//  ViewOrientation.swift
//  Rooms
//
//  Created by Gabriella Lianti on 24/10/25.
//

/// How a list view should be presented
public enum ViewOrientation {
  
  /// Present the items as a list of items
  case list
  
  /// Present the items as a grid of card
  case card
  
  @available(*, deprecated, renamed: "list")
  public static var List: Self { .list }
  
  @available(*, deprecated, renamed: "card")
  public static var Card: Self { .card }
  
  /// Switch from ``list`` to ``card`` display
  public mutating func toggle() {
    switch self {
    case .card:
      self = .list
    case .list:
      self = .card
    }
  }
  
  public func toggled() -> Self {
    var copy = self
    copy.toggle()
    return copy
  }
  
}
