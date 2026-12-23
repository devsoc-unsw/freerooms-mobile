//
//  ServicesCLI.swift
//  FreeroomsKit
//
//  Created by Matthew Yuen on 21/12/2026.
//

#if os(macOS)
import ArgumentParser
import FreeroomsServices
import Foundation

enum SupportedModel: String, CaseIterable, ExpressibleByArgument {
  case room = "Room"
  case building = "Building"
}

@main
struct EntryPoint: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "ServicesCLI",
    abstract: "Allows direct interaction with FreeroomsKit services",
  )

  @Option(name: .shortAndLong, help: "The model type to fetch.")
  var modelType: SupportedModel

  @Option(name: .shortAndLong, help: "The output path for the fetched data. Defaults to stdout.")
  var outputPath: String?
  
  mutating func run() async throws {
    let serviceGroup = ServiceGroup.production()
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data: Data

    switch modelType {
    case .building:
      data = try await encoder.encode(serviceGroup.buildingService.fetchBuildings())
    case .room:
      data = try await encoder.encode(serviceGroup.roomService.fetchAllRooms())
    }

    if let outputPath {
      let outputURL = URL(filePath: outputPath)
      try data.write(to: outputURL)
    } else {
      let string = String(data: data, encoding: .utf8)!
      print(string)
    }
  }
}
#else
@main
struct Entrypoint {
  static func main() {
    fatalError("ServicesCLI is only supported on macOS.")
  }
}
#endif
