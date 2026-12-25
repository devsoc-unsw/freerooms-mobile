//
//  RoomViewModel.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 25/12/2026.
//

public import Foundation
public import VISOR
public import FreeroomsModels
public import FreeroomsServices
import VISORObservation

@ViewModel
@MainActor
@Observable
public final class RoomViewModel {
  public final class State {
    @Bound(source: \RoomViewModel.interactor.source)
    public private(set) var bookings = Interactor.OutputSnapshot.loading
  }
  
  public enum Action {
    case onFirstAppear
  }
  
  public func handle(_ action: Action) -> ActionCompletion {
    switch action {
    case .onFirstAppear:
      Task { await interactor.fetchBookings(with: roomId) }
      break
    }
    return .completed
  }
  
  public let state = State()
  public let roomId: Room.ID
  
  public init(
    roomId: Room.ID,
    router: FreeroomsNavigationScene.Router,
    roomService: any RoomServiceProtocol)
  {
    self.roomId = roomId
    self.router = router
    self.interactor = Interactor(roomService: roomService)
  }
  
  private let interactor: Interactor
  private let router: FreeroomsNavigationScene.Router
}

// MARK: - Interactor

extension RoomViewModel {
  
  internal final actor Interactor {
    private let roomService: any RoomServiceProtocol
    private nonisolated let channel = ObservationChannel<OutputSnapshot>(.loading)
    
    typealias OutputSnapshot = Loadable<[RoomBooking], any Error>
    
    init(roomService: any RoomServiceProtocol) {
      self.roomService = roomService
    }
    
    nonisolated var source: ObservationSource<OutputSnapshot> {
      channel.source
    }
    
    func fetchBookings(with roomId: Room.ID) async {
      do {
        let bookings = try await roomService.fetchBookings(forRoomWithId: roomId)
        channel.publish(.loaded(bookings))
      } catch {
        channel.publish(.failure(error))
      }
    }
    
  }
  
}
