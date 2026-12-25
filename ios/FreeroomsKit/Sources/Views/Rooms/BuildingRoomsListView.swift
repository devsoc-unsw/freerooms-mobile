//
//  BuildingRoomsListView.swift
//  Rooms
//
//  Created by Yanlin Li  on 17/9/2025.
//

public import SwiftUI
import FreeroomsCompatability
import FreeroomsModels
public import FreeroomsViewModels
public import VISOR

@LazyViewModel(BuildingRoomsViewModel.self)
public struct BuildingRoomsListView: View {
  public let buildingName: String
  
  public init(buildingName: String) {
    self.buildingName = buildingName
  }
  
  public var body: some View {
    content
      .navigationTitle(buildingName)
  }
  
  @ViewBuilder
  public func readyContent(
    viewModel: BuildingRoomsViewModel,
    state: BuildingRoomsViewModel.State
  ) -> some View {
    RoomsListContent(state: state, send: send)
      .onFirstAppear {
        send(.onFirstAppear)
      }
  }
}

private struct RoomsListContent: View {
  private let state: BuildingRoomsViewModel.State
  private let send: ViewModelActionSender<BuildingRoomsViewModel>
  
  @State private var rowHeight: CGFloat?
  
  init(
    state: BuildingRoomsViewModel.State,
    send: ViewModelActionSender<BuildingRoomsViewModel>
  ) {
    self.state        = state
    self.send         = send
  }
  
  var body: some View {
    List {
      switch state.rooms {
      case .empty:
        noRoomsView
      case .loaded(let rooms) where rooms.isEmpty:
        noRoomsView
      case .failure(let error):
        errorView(for: error)
      case .loading:
        roomsList(rooms: Room.placeholders())
          .redacted(reason: .placeholder)
      case .loaded(let rooms):
        roomsList(rooms: rooms)
      }
    }
    .scrollDisabled(state.rooms.isLoading)
  }
  
  @ViewBuilder
  private var noRoomsView: some View {
    
  }
  
  @ViewBuilder
  private func errorView(for error: any Error) -> some View {
    
  }
  
  @ViewBuilder
  private func roomsList(rooms: [Room]) -> some View {
    ForEach(rooms.polyfillEnumerated(), id: \.element.id) { (i, room) in
      GenericListRowView(
        rowHeight: $rowHeight,
        item: room,
        index: i,
        itemCount: rooms.count,
        isLoading: state.rooms.isLoading,
        onSelect: {
          send(.didSelectRoom($0))
        },
        imageProvider: {
          RoomImage[$0]
        })
      {
        RoomListRow(rowHeight: $rowHeight, room: $0)
      }
    }
  }
  
}

#Preview("Building Rooms") {
  NavigationStack {
    BuildingRoomsListView(buildingName: "BUILDING_NAME")
      .previewEnvironment()
  }
}

/*

// MARK: - RoomsListView

public struct RoomsListView: View {

  // MARK: Lifecycle

  public init(
    building: Building,
    path: Binding<NavigationPath>,
    imageProvider: @escaping (String) -> CachedImage)
  {
    self.building = building
    _path = path
    self.imageProvider = imageProvider
  }

  // MARK: Public

  public var body: some View {
    let rooms = roomViewModel.getDisplayedRooms(for: building.id)

    return List {
      imageProvider(building.id)
        .frame(
          height: screenHeight
            * RoomLayoutConstants.buildingHeroImageHeightFraction)
        .clipShape(
          RoundedRectangle(
            cornerRadius: RoomLayoutConstants.buildingHeroImageCornerRadius))
        .listRowInsets(EdgeInsets()) // remove default list padding
        .listRowBackground(Color.clear) // optional, to keep background consistent
        .padding(.bottom)

      RoomList(
        rooms: rooms,
        isLoading: roomViewModel.isLoading,
        path: $path,
        rowHeight: $rowHeight)
    }
    .refreshable {
      await roomViewModel.reloadRooms()
    }
    .background(InteractivePopGestureEnabler())
    .navigationBarBackButtonHidden(true)
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        Button("Back", systemImage: "chevron.left") {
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
        HStack {
          Button {
            roomViewModel.getRoomsInOrder()
          } label: {
            Image(systemName: "arrow.up.arrow.down")
              .resizable()
              .frame(
                width: RoomLayoutConstants.toolbarSortIconWidth,
                height: RoomLayoutConstants.toolbarIconHeight)
          }
        }
        .padding(RoomLayoutConstants.toolbarIconPadding)
        .foregroundStyle(theme.accent.primary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(theme.background.primary)
  }

  // MARK: Internal

  @Binding var path: NavigationPath
  @State var rowHeight: CGFloat?

  let screenHeight = UIScreen.main.bounds.height

  let imageProvider: (String) -> CachedImage

  // MARK: Private

  @Environment(\.dismiss) private var dismiss
  @Environment(Theme.self) private var theme
  @Environment(LiveRoomViewModel.self) private var roomViewModel

  private var building: Building

}

*/

/*

// MARK: - InteractivePopGestureEnabler

private struct InteractivePopGestureEnabler: UIViewControllerRepresentable {
  final class Controller: UIViewController {
    override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      navigationController?.interactivePopGestureRecognizer?.isEnabled = true
      navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }
  }

  func makeUIViewController(context _: Context) -> Controller {
    Controller()
  }

  func updateUIViewController(_: Controller, context _: Context) { }
}

*/

/*

// MARK: - PreviewWrapper

private struct PreviewWrapper: View {
  @State var path = NavigationPath()

  var body: some View {
    let viewModel: LiveRoomViewModel = PreviewRoomViewModel()
    return RoomsListView(
      building: Building(
        name: "AGSM",
        id: "K-B16",
        latitude: 0,
        longitude: 0,
        aliases: [],
        numberOfAvailableRooms: 1),
      path: $path,
      imageProvider: {
        RoomImage[$0] // This closure captures BuildingImage
      })
      .environment(viewModel)
      .defaultTheme()
  }
}

#Preview {
  PreviewWrapper()
}

*/
