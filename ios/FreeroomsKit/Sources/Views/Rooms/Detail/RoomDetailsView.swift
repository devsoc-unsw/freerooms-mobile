//
//  RoomDetailsView.swift
//  Rooms
//
//  Created by Yanlin Li  on 18/9/2025.
//

public import SwiftUI
public import VISOR
import FreeroomsCompatability
public import FreeroomsModels
public import FreeroomsViewModels

@LazyViewModel(RoomViewModel.self)
public struct RoomDetailsView: View {
  private let roomId: Room.ID
  
  public init(roomId: Room.ID) {
    self.roomId = roomId
  }
  
  public var body: some View {
    ScrollView {
      RoomImage[roomId, .large]
        .scaledToFit()
        .clipped()
      content
        .padding()
    }
    .ignoresSafeArea()
  }
  
  @ViewBuilder
  public var pendingContent: some View {
    pendingInformation
  }
  
  func readyContent(state: RoomViewModel.State) -> some View {
    RoomDetailsContent(
      state: state,
      send: send,
      roomId: roomId)
    .onFirstAppear {
      send(.onFirstAppear)
    }
  }
}

@MainActor
@ViewBuilder
private var pendingInformation: some View {
  RoomInformationView(
    room: .placeholder,
    rating: nil,
    isFavourite: .constant(false))
  .redacted(reason: .placeholder)
}

// MARK: - Room Details Content

private struct RoomDetailsContent: View {
  private let state: RoomViewModel.State
  private let send: ViewModelActionSender<RoomViewModel>
  private let roomId: Room.ID
  
  init(
    state: RoomViewModel.State,
    send: ViewModelActionSender<RoomViewModel>,
    roomId: Room.ID)
  {
    self.state = state
    self.send = send
    self.roomId = roomId
  }
  
  var body: some View {
    VStack {
      informationView
    }
  }
  
  @ViewBuilder
  private var informationView: some View {
    #warning("TODO: Handle failure")
    switch state.room {
    case .loading, .empty, .failure:
      pendingInformation
    case .loaded(let room):
      RoomInformationView(
        room: room,
        rating: state.roomRating.value,
        isFavourite: .constant(false))
    }
  }
}

#Preview {
  @Previewable let room = Room.previewData[0]
  NavigationStack {
    RoomDetailsView(roomId: room.id)
      .previewEnvironment()
  }
}

/*

// MARK: - RoomDetailsView

public struct RoomDetailsView: View {

  // MARK: Lifecycle

  public init(room: Room) {
    self.room = room
  }

  // MARK: Public

  public var body: some View {
    VStack(spacing: 0) {
      RoomImage[room.id, .large]
        .scaledToFill()
        .frame(height: screenHeight * RoomLayoutConstants.imageHeightFraction)
        .clipped()
        .ignoresSafeArea()

      Spacer()
    }
    .background(theme.background.primary)
    .sheet(isPresented: $showDetails) {
      RoomDetailsSheetView(room: room, isFavourite: favouriteBinding) {
        showDetails = false
        dismiss()
      }
      .environment(roomViewModel)
      .environment(theme)
      .presentationDetents(detentHeights, selection: $detent)
      .presentationBackgroundInteraction(.enabled)
      .presentationBackground(theme.background.primary)
      .presentationCornerRadius(30)
      .interactiveDismissDisabled()
    }
    .background(
      NavigationPopObserver {
        showDetails = false
      })
    .navigationBarBackButtonHidden(true)
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        Button("Back", systemImage: "chevron.left") {
          showDetails = false
          // TODO:
          // clear room bookings here instead of on appear
          dismiss()
        }
        .padding(.vertical, 4)
        .font(.title2)
        .buttonBorderShape(.circle)
        .liquidGlass(
          glass: {
            $0
          },
          fallback: {
            $0
              .padding(8)
              .buttonStyle(.borderedProminent)
              .tint(theme.background.primary.opacity(0.8))
              .foregroundStyle(theme.accent.primary)
          })
      }

      ToolbarItem(placement: .topBarTrailing) {
        Section {
          RoomLabel(leftLabel: "Capacity", rightLabel: String(room.capacity))
        }
        .controlSize(.large)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .liquidGlass(
          glass: {
            $0
          },
          fallback: {
            $0
              .background(theme.background.primary.opacity(0.8))
              .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
          })
      }
    }
  }

  // MARK: Internal

  let detentHeights: Set<PresentationDetent> = [
    RoomLayoutConstants.sheetMediumDetent,
    .large,
  ]

  // MARK: Private

  @Environment(\.dismiss) private var dismiss
  @Environment(Theme.self) private var theme
  @Environment(LiveRoomViewModel.self) private var roomViewModel

  @State private var detent = RoomLayoutConstants.sheetMediumDetent
  @State private var showDetails = true

  private let screenHeight = UIScreen.main.bounds.height
  private let room: Room

  private var favouriteBinding: Binding<Bool> {
    Binding(
      get: { roomViewModel.isFavorite(roomID: room.id) },
      set: { _ in roomViewModel.toggleFavorite(roomID: room.id) })
  }
}

#Preview {
  NavigationStack {
    RoomDetailsView(room: Room.exampleOne)
      .environment(PreviewRoomViewModel() as LiveRoomViewModel)
      .defaultTheme()
  }
}

extension View {
  @ViewBuilder
  func liquidGlass(
    glass: (Self) -> some View,
    fallback: (Self) -> some View)
    -> some View
  {
    if #available(iOS 26.0, *) {
      glass(self)
    } else {
      fallback(self)
    }
  }
}

// MARK: - NavigationPopObserver

/// Observes the navigation controller's interactive pop gesture to:
/// 1. Dismiss the room availability sheet when the pop completes.
/// 2. Shrink the sheet height proportionally during the back-swipe.
///
/// Sheet tracking works entirely through UIKit to avoid SwiftUI re-renders
/// that would fight the detent changes. On gesture `.began` the current
/// `UISheetPresentationController` detents are saved and replaced with a
/// single custom detent whose height is re-resolved via `invalidateDetents()`
/// on each `.changed` event. If the pop is cancelled the original detents
/// are restored with `animateChanges`.
private struct NavigationPopObserver: UIViewControllerRepresentable {
  class Controller: UIViewController {

    // MARK: Lifecycle

    init(onDismiss: @escaping () -> Void) {
      self.onDismiss = onDismiss
      super.init(nibName: nil, bundle: nil)
    }

    required init?(coder _: NSCoder) { fatalError("NavigationPopObserver should not be created in interface builder") }

    // MARK: Internal

    var onDismiss: () -> Void

    override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      guard gestureRecogniser == nil, let nav = navigationController else { return }
      // Re-enable the system back swipe disabled by .navigationBarBackButtonHidden(true)
      nav.interactivePopGestureRecognizer?.isEnabled = true
      nav.interactivePopGestureRecognizer?.delegate = nil
      if let recogniser = nav.interactivePopGestureRecognizer {
        recogniser.addTarget(self, action: #selector(handlePopGesture(_:)))
        gestureRecogniser = recogniser
      }
    }

    override func viewDidDisappear(_ animated: Bool) {
      super.viewDidDisappear(animated)
      gestureRecogniser?.removeTarget(self, action: #selector(handlePopGesture(_:)))
      gestureRecogniser = nil
    }

    override func viewWillDisappear(_ animated: Bool) {
      super.viewWillDisappear(animated)
      if let coord = transitionCoordinator, coord.isInteractive {
        coord.notifyWhenInteractionChanges { context in
          if !context.isCancelled {
            self.onDismiss()
          }
        }
      }
    }

    // MARK: Private

    private weak var gestureRecogniser: UIGestureRecognizer?
    private var isTrackingSwipe = false

    // Sheet height tracking — all state lives here (not in SwiftUI)
    // so that updates bypass the render loop and go straight to UIKit.
    private weak var sheetController: UISheetPresentationController?
    private var savedDetents: [UISheetPresentationController.Detent] = []
    private var savedSelectedIdentifier: UISheetPresentationController.Detent.Identifier?
    private var baseHeight: CGFloat = 0
    private var targetHeight: CGFloat = 0

    /// Custom detent whose resolver re-reads `targetHeight` each time
    /// `invalidateDetents()` is called, giving smooth per-frame tracking.
    private lazy var dynamicDetent: UISheetPresentationController.Detent =
      .custom(identifier: .init("swipe")) { [weak self] _ in
        self?.targetHeight
      }

    /// Walks up the view controller hierarchy to find the presented sheet.
    private func findSheetController() -> UISheetPresentationController? {
      var vc: UIViewController? = self
      while let current = vc {
        if let sheet = current.presentedViewController?.sheetPresentationController {
          return sheet
        }
        vc = current.parent
      }
      return nil
    }

    private func restoreDetents() {
      guard let sheet = sheetController else { return }
      sheet.animateChanges {
        sheet.detents = self.savedDetents
        sheet.selectedDetentIdentifier = self.savedSelectedIdentifier
      }
    }

    @objc
    private func handlePopGesture(_ recogniser: UIPanGestureRecognizer) {
      let screenWidth = view.bounds.width
      guard screenWidth > 0 else { return }

      switch recogniser.state {
      case .began:
        guard let sheet = findSheetController() else { return }
        sheetController = sheet
        savedDetents = sheet.detents
        savedSelectedIdentifier = sheet.selectedDetentIdentifier
        baseHeight = sheet.presentedView?.frame.height ?? 0
        targetHeight = baseHeight
        isTrackingSwipe = true
        sheet.detents = [dynamicDetent]
        sheet.selectedDetentIdentifier = .init("swipe")

      case .changed:
        guard isTrackingSwipe else { return }
        let translation = recogniser.translation(in: view).x
        let progress = min(max(translation / screenWidth, 0), 1)
        targetHeight = max(1, baseHeight * (1 - progress))
        sheetController?.invalidateDetents()

      case .ended, .cancelled:
        guard isTrackingSwipe else { return }
        isTrackingSwipe = false

        if recogniser.state == .cancelled {
          restoreDetents()
          return
        }

        if let transCoord = navigationController?.transitionCoordinator {
          transCoord.notifyWhenInteractionChanges { [weak self] context in
            guard let self, context.isCancelled else { return }
            restoreDetents()
          }
        } else {
          restoreDetents()
        }

      default:
        break
      }
    }
  }

  let onDismiss: () -> Void

  func makeUIViewController(context _: Context) -> Controller {
    Controller(onDismiss: onDismiss)
  }

  func updateUIViewController(_ controller: Controller, context _: Context) {
    controller.onDismiss = onDismiss
  }

}

*/
