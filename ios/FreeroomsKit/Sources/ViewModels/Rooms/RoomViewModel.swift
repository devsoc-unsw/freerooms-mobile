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
    public private(set) var room        = Loadable<Room, any Error>.loading
    public private(set) var roomRating  = Loadable<RoomRating, any Error>.loading
    public private(set) var bookings    = Loadable<Room, any Error>.loading
  }
  
  public enum Action {
    case onFirstAppear
    case refresh
  }
  
  public func handle(_ action: Action) -> ActionCompletion {
    switch action {
    case .onFirstAppear:
      refresh.run {
        await self.fetchRoomInfo(forceRefresh: false)
      }.completion
    case .refresh:
      refresh.run {
        await self.fetchRoomInfo(forceRefresh: true)
      }.completion
    }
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
    self.interactor = Interactor(roomService: roomService, roomId: roomId)
  }
  
  private let interactor: Interactor
  private let router: FreeroomsNavigationScene.Router
  private let refresh = LatestEffect()
  
  private func fetchRoomInfo(forceRefresh: Bool = false) async {
    updateState(\.room, to: .loading)
    updateState(\.roomRating, to: .loading)
    
    // Attempt to fetch the room first
    do {
      let room = try await interactor.fetchRoom(forceRefresh: forceRefresh)
      updateState(\.room, to: .loaded(room))
    } catch {
      // Mark both as failed
      updateState(\.room, to: .failure(error))
      updateState(\.roomRating, to: .failure(error))
      return
    }
    
    // Fetch the room rating
    do {
      let roomRating = try await interactor.fetchRoomRating(forceRefresh: forceRefresh)
      updateState(\.roomRating, to: .loaded(roomRating))
    } catch {
      updateState(\.roomRating, to: .failure(error))
      return
    }

  }
  
}

// MARK: - Interactor

extension RoomViewModel {
  
  internal final actor Interactor {
    private let roomService: any RoomServiceProtocol
    private let roomId: Room.ID
    
    init(roomService: any RoomServiceProtocol, roomId: Room.ID) {
      self.roomService = roomService
      self.roomId = roomId
    }
    
    func fetchRoom(forceRefresh: Bool = false) async throws -> Room {
      try await ServiceConfiguration.$allowCache.withValue(!forceRefresh) {
        try await roomService.fetchRoom(with: roomId)
      }
    }
    
    func fetchRoomRating(forceRefresh: Bool = false) async throws -> RoomRating {
      try await ServiceConfiguration.$allowCache.withValue(!forceRefresh) {
        try await roomService.fetchRoomRating(forRoomWithId: roomId)
      }
    }
    
  }
  
}
