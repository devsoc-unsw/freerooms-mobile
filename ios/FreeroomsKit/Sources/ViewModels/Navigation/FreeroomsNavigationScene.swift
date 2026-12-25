//
//  FreeroomsNavigationScene.swift
//  CommonUI
//
//  Created by Matthew Yuen on 26/11/2026.
//

public import FreeroomsModels
public import VISOR

public struct FreeroomsNavigationScene: NavigationScene {
  public typealias Router = VISOR::Router<Self>

  public enum Push: PushDestination {
    #warning("""
      FIXME: Change this to Room.ID instead of Room
      Make this change once we can either retrieve room information from the server cheaply, \
      or agressively cache fetched rooms on device (allowing cheap lookup for a room with a given id).
      """)
    case room(Room)
    case building(id: Building.ID, name: String)
    case booking(id: WeeklyBooking.ID)
  }

  public typealias Root = FreeroomsTab
}
