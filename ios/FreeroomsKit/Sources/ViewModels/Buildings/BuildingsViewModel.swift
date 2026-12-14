//
//  BuildingsViewModel.swift
//  Buildings
//
//  Created by Yanlin Li  on 3/7/2025.
//

import Foundation
public import Observation
public import VISOR
import VISORObservation
import OSLog
import FreeroomsCompatability
public import FreeroomsModels
public import FreeroomsServices

@ViewModel
@MainActor
@Observable
public final class BuildingsViewModel {
  public final class State {
    public private(set) var isLoading: Bool = false
    public private(set) var sortOptions: Building.SortOptions = .alphabetical
    
    // Display
    public private(set) var display: ViewOrientation = .list
    
    // Searching
    public private(set) var searchText: String = ""
    
    // Error Handling
    public private(set) var loadBuildingErrorMessage: AlertError? = nil
    
    @Bound(source: \BuildingsViewModel.interactor.source)
    public private(set) var buildings: CampusBuildings?

  }
  
  public enum Action {
    
    /// Updates the current search text
    @StateBinding(\State.searchText)
    case updateSearchText(String)
    
    /// Updates current options for sorting
    case updateSortOptions(Building.SortOptions)
    
    /// Changes from `ViewOrientation.list` to `ViewOrientation.card`
    case toggleDisplay
    
    /// Reverses the current sort options
    case reverseSortOptions
    
    /// Loads an initial list of buildings if needed
    ///
    /// This action checks with the `BuildingService` and makes sure buildings are loaded.
    case loadBuildingsIfNeeded
    
    /// Unconditionally loads buildings from the  `BuildingService`
    case refreshBuildings
    
    /// The user selected the building with the given id
    case didSelectBuilding(Building.ID)
  }
  
  @discardableResult
  public func handle(_ action: Action) -> ActionCompletion {
    switch action {
      
    case .updateSearchText(let newSearch):
      updateState(\.searchText, to: newSearch)
      return queryEffect.run { await self.interactor.setSearchQuery(newSearch) }.completion
      
    case .updateSortOptions(let newOptions):
      updateState(\.sortOptions, to: newOptions)
      queryEffect.run { await self.interactor.setSortOptions(newOptions) }
      return .completed
      
    case .toggleDisplay:
      updateState(\.display, to: state.display.toggled())
      return .completed
      
    case .reverseSortOptions:
      let newOptions = state.sortOptions.reversed()
      updateState(\.sortOptions, to: newOptions)
      queryEffect.run { await self.interactor.setSortOptions(newOptions) }
      return .completed
      
    case .refreshBuildings:
      updateState(\.isLoading, to: true)
      return loadingEffect.run(for: self, operation: buildingService.fetchBuildings) { owner, result in
        
        // Remeover to set isLoading back to false
        owner.updateState(\.isLoading, to: false)
        
        // The buildings will update in the UI due to the fact that State.buildings
        // is bound to buildingService.source
        
        // Present the error if it occurs
        if case .failure(let error) = result {
          owner.updateState(
            \.loadBuildingErrorMessage,
             to: AlertError(message: error.localizedDescription))
        }
        
      }.completion
      
    case .loadBuildingsIfNeeded:
      return loadingEffect.run { [self] in
        guard await !self.buildingService.hasFetched else {
          await self.interactor.republish()
          return
        }
        updateState(\.isLoading, to: true)
        defer { updateState(\.isLoading, to: false) }
        try await buildingService.fetchBuildings()
      }.completion
      
    case .didSelectBuilding(let id):
      router.push(.building(id: id))
      return .completed
    }
  }
  
  public init(
    router: FreeroomsNavigationScene.Router,
    buildingService: any BuildingServiceProtocol)
  {
    self.router = router
    self.buildingService = buildingService
    self.interactor = Interactor(inputSource: buildingService.source)
    
    // Begin observing buildings changes
    self.observationEffect.run(operation: interactor.observe)
  }
  
  public let state = State()
  public let router: FreeroomsNavigationScene.Router
  public let buildingService: any BuildingServiceProtocol
  
  private let interactor: Interactor
  private let loadingEffect = LatestEffect()
  private let observationEffect = LatestEffect()
  private let queryEffect = LatestEffect()
}

// MARK: - Interactor

extension BuildingsViewModel {
  
  /// Acts as an adaptor between the ``buildingService`` and the `ViewModel`
  internal final actor Interactor {
    typealias InputSnapshot = [Building]?
    typealias OutputSnapshot = CampusBuildings?
    
    private nonisolated let inputSource: ObservationSource<InputSnapshot>
    private nonisolated let channel = ObservationChannel<OutputSnapshot>(nil)
    
    /// The last applied search query, or `""`
    private var searchQuery: String = ""
    
    /// The last applied sort option, or `Building.SortOptions.alphabetical`
    private var sortOptions: Building.SortOptions = .alphabetical
    
    private nonisolated let logger = Logger(
      subsystem: "app.devsoc.Freerooms.BuildingsViewModels",
      category: "BuildingViewModel.Interactor")
    
    init(inputSource: ObservationSource<InputSnapshot>) {
      self.inputSource = inputSource
    }
    
    nonisolated var source: ObservationSource<OutputSnapshot> {
      channel.source
    }
    
    /// Observe ``source`` for changes
    ///
    /// Call this method within a ``ViewModel`` managed task.
    /// Trigger task cancellation to stop observing.
    func observe() async throws {
      logger.trace("[\(objectLogString(self), privacy: .public)] Began observing buildings")
      defer { logger.trace("[\(objectLogString(self), privacy: .public)] Stopped observing buildings") }
      for try await snapshot in inputSource {
        update(from: snapshot)
      }
    }
    
    /// Signal that the search query was updated, and refilter results
    ///
    /// If there are no current results, does nothing
    func setSearchQuery(_ query: String) {
      guard let latestBuildings = inputSource.currentSnapshot() else { return }
      let latest = CampusBuildings(from: sortOptions.sort(latestBuildings))
      self.searchQuery = query
      
      // Ignore empty search queries
      guard !query.isEmpty else {
        channel.publish(latest)
        return
      }
      
      // Filter the buildings based on search query
      let filtered = latest.filter { $0.name.localizedStandardContains(query) }
      channel.publish(filtered)
    }
    
    func setSortOptions(_ option: Building.SortOptions) {
      guard let latestBuildings = inputSource.currentSnapshot() else { return }
      let latest = CampusBuildings(from: option.sort(latestBuildings))
      self.sortOptions = option
      channel.publish(latest)
    }
    
    /// Convert building updates into `CampusBuildings`
    private func update(from snapshot: InputSnapshot) {
      guard let snapshot else {
        channel.publish(nil)
        return
      }
      return channel.publish(CampusBuildings(from: snapshot))
    }
    
    /// Republishes the latest snapshot
    ///
    /// Use this to receive a new snapshot when using cached fetched buildings.
    /// This is necessary when multiple scenes are used.
    func republish() {
      update(from: inputSource.currentSnapshot())
    }
    
    #warning("TODO: Handle when buildings source updates for filters and sorting")
    
  }
  
}

/*

// MARK: - BuildingViewModel

@MainActor
public protocol BuildingViewModel: Observable {
  var buildings: CampusBuildings { get }
  var filteredBuildings: CampusBuildings { get }
  var displayedBuildings: CampusBuildings { get }
  var allBuildings: [Building] { get }
  var sortOptions: Building.SortOptions { get set }
  var isLoading: Bool { get }
  var hasLoaded: Bool { get }
  var loadBuildingErrorMessage: AlertError? { get set }
  var searchText: String { get set }
  var placeHolderBuildings: CampusBuildings { get }

  func getBuildingsInOrder()
  func onAppear()
  func loadBuildings() async
  func reloadBuildings() async
}

// MARK: - LiveBuildingViewModel

@Observable
public class LiveBuildingViewModel: BuildingViewModel {

  // MARK: Lifecycle

  public init(interactor: BuildingInteractor) {
    self.interactor = interactor
  }

  // MARK: Public

  public var hasLoaded = false
  public var sortOptions = Building.SortOptions.alphabetical
  public var isLoading = false
  public var searchText = ""
  public var loadBuildingErrorMessage: AlertError?

  public var buildings: CampusBuildings = CampusBuildings()

  public var displayedBuildings: CampusBuildings {
    let isEmpty = buildings.upper.isEmpty && buildings.middle.isEmpty && buildings.lower.isEmpty

    if isLoading, isEmpty {
      return placeHolderBuildings
    }

    return filteredBuildings
  }

  public var filteredBuildings: CampusBuildings {
    interactor.filterBuildingsByQueryString(buildings, by: searchText)
  }

  public var allBuildings: [Building] {
    Building.SortOptions.alphabetical.sort(buildings.all)
  }

  public func reloadBuildings() {
    Task {
      isLoading = true
      defer { isLoading = false }
      let buildingResult: Result<[Building], FetchBuildingsError>
      buildingResult = await interactor.getBuildings(sortedBy: sortOptions)

      // Fetch buildings with the determined sort order

      switch buildingResult {
      case .success(let fetchedBuildings):
        let uniqueBuildings = uniqueById(fetchedBuildings)

        let upper = interactor.getBuildingsFilteredByCampusSection(buildings: uniqueBuildings, .upper)
        let middle = interactor.getBuildingsFilteredByCampusSection(buildings: uniqueBuildings, .middle)
        let lower = interactor.getBuildingsFilteredByCampusSection(buildings: uniqueBuildings, .lower)

        buildings.upper = sortOptions.sort(upper)
        buildings.middle = sortOptions.sort(middle)
        buildings.lower = sortOptions.sort(lower)

      case .failure(let error):
        loadBuildingErrorMessage = AlertError(message: error.clientMessage)
      }
    }
  }

  public func getLoadingStatus() -> Bool {
    isLoading
  }

  public func onAppear() {
    // Load buildings once when the view appears
    Task {
      await loadBuildings()
    }

    hasLoaded = true
  }

  public func loadBuildings() async {
    isLoading = true

    // Fetch all buildings once, then derive sections in-memory
    let buildingResult = await interactor.getBuildings(sortedBy: .alphabetical)

    switch buildingResult {
    case .success(let fetchedBuildings):
      let uniqueBuildings = uniqueById(fetchedBuildings)

      let upper = interactor.getBuildingsFilteredByCampusSection(buildings: uniqueBuildings, .upper)
      let middle = interactor.getBuildingsFilteredByCampusSection(buildings: uniqueBuildings, .middle)
      let lower = interactor.getBuildingsFilteredByCampusSection(buildings: uniqueBuildings, .lower)

      buildings.upper = sortOptions.sort(upper)
      buildings.lower = sortOptions.sort(lower)
      buildings.middle = sortOptions.sort(middle)

    case .failure(let error):
      loadBuildingErrorMessage = AlertError(message: error.clientMessage)
    }

    isLoading = false
  }

  public func getBuildingsInOrder() {
    guard !isLoading else { return }
    isLoading = true
    sortOptions.reverse()

    buildings.upper = sortOptions.sort(buildings.upper)
    buildings.lower = sortOptions.sort(buildings.lower)
    buildings.middle = sortOptions.sort(buildings.middle)

    isLoading = false
  }

  // MARK: Private

  private var interactor: BuildingInteractor

  private func uniqueById(_ input: [Building]) -> [Building] {
    var seen = Set<String>()
    return input.filter { seen.insert($0.id).inserted }
  }

}

// MARK: - PreviewBuildingViewModel

@Observable
public class PreviewBuildingViewModel: LiveBuildingViewModel {

  public init() {
    super.init(interactor: BuildingInteractor(
      buildingService: PreviewBuildingService(),
      locationService: LiveLocationService(locationManager: LiveLocationManager())))
  }
}

*/
