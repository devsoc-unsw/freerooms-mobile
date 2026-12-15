//
//  OnFirstAppear.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 16/12/2026.
//

public import SwiftUI

private nonisolated struct OnFirstAppear: ViewModifier {
  private let action: () -> Void
  @State private var isFirstAppear: Bool = true
  
  init(action: @escaping () -> Void) {
    self.action = action
  }
  
  func body(content: Content) -> some View {
    content
      .onAppear {
        guard isFirstAppear else { return }
        action()
        isFirstAppear = false
      }
  }
}

extension View {
  /// Runs the provided `action` once, when the view first appears
  ///
  /// - Parameters:
  ///   - action: The aciton to execute
  public nonisolated func onFirstAppear(perform action: @escaping () -> Void) -> some View {
    modifier(OnFirstAppear(action: action))
  }
}
