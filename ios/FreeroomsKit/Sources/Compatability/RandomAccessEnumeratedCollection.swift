//
//  RandomAccessEnumeratedCollection.swift
//  CommonUI
//
//  Created by Matthew Yuen on 29/11/2026.
//

/// A `RandomAccessCollection` adapter that adds the index to its element type.
/// 
/// This acts the same as `Collection.enumerated()` but supports random access before `iOS 26`
/// and aligned releases.
public struct RandomAccessEnumeratedCollection<Base: RandomAccessCollection>: RandomAccessCollection {
  
  public typealias Index = Base.Index
  public typealias Element = (index: Index, element: Base.Element)
  
  public let base: Base
  
  public init(_ base: Base) {
    self.base = base
  }
  
  public subscript(position: Base.Index) -> Element {
    return (position, base[position])
  }
  
  public var startIndex: Index {
    base.startIndex
  }
  
  public var endIndex: Index {
    base.endIndex
  }
  
  public func index(before i: Index) -> Index {
    base.index(before: i)
  }
  
  public func index(after i: Index) -> Index {
    base.index(after: i)
  }
  
}

extension RandomAccessCollection {
  /// Behaves the same as `Collection.enumerated()`, but supports random access before `iOS 26` and aligned releases.
  public func polyfillEnumerated() -> RandomAccessEnumeratedCollection<Self> {
    RandomAccessEnumeratedCollection(self)
  }
}
