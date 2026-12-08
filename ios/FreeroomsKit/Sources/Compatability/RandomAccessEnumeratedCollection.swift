//
//  RandomAccessEnumeratedCollection.swift
//  CommonUI
//
//  Created by Matthew Yuen on 29/11/2026.
//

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
  public func polyfillEnumerated() -> RandomAccessEnumeratedCollection<Self> {
    RandomAccessEnumeratedCollection(self)
  }
}
