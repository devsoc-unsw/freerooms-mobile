//
//  URLSessionHTTPClient.swift
//  Networking
//
//  Created by Anh Nguyen on 23/4/2025.
//

public import Foundation

// MARK: - URLSessionHTTPClient

@available(*, deprecated, message: "Use HTTPSession directly instead")
public struct URLSessionHTTPClient: HTTPClient, Sendable {

  // MARK: Lifecycle

  public init(session: any HTTPSession) {
    self.session = session
  }

  // MARK: Public

  public func get(from url: URL) async -> HTTPClientResult {
    do {
      let (data, urlResponse) = try await session.data(from: url)
      guard let httpUrlResponse = urlResponse as? HTTPURLResponse else {
        return .failure(HTTPClientError.invalidHTTPResponse)
      }
      return .success((data, httpUrlResponse))
    } catch {
      return .failure(HTTPClientError.networkFailure)
    }
  }

  // MARK: Private

  private var session: any HTTPSession
}

// MARK: - HTTPSession

/// A protocol modeling the `data(from:)` method of `URLSession`
///
/// Conform custom mock classes to this `protocol` in order test server responses are correctly handled.
///
/// `URLSession` already conforms to this `protocol`.
public protocol HTTPSession: AnyObject, Sendable {
  
  /// Fetches data from the provided `URL`
  ///
  /// Don't call this method directly. Instead, prefer to use ``decodableJSONData(from:as:)``
  /// which handles rejecting failure responses and decoding data in addition to making the request.
  ///
  /// - Parameters:
  ///   - url: The `URL` to fetch data from
  ///
  /// - Returns:
  ///   The `Data` and `URLResponse` if the request was successful
  ///
  func data(from url: URL) async throws -> (Data, URLResponse)
  
  /// Attempts to load `Decodable` **JSON** data from the provided `URL`
  ///
  /// This convenience method allows for both fetching and decoding from a network location using one function call.
  ///
  /// - Parameters:
  ///   - url: The `URL` to load from.
  ///   - type: The type to decode to
  ///
  /// - Returns:
  ///   The data, decoded as the provided  `type`.
  ///
  /// - Throws:
  ///   ``HTTPSessionError`` when an error occurs:
  ///   - ``HTTPSessionError/failedToMakeRequest(url:error:)``: When the network request fails
  ///   - ``HTTPSessionError/unacceptableStatusCode(url:response:)``: When the status code isn't a success status
  ///   - ``HTTPSessionError/decodingFailed(url:data:type:error:)``: When the data could not be decoded into the desired type
  ///
  /// - Note:
  ///   This is meant to be a replacement for `NetworkCodableLoader`.
  ///
  func decodableJSONData<T: Decodable & SendableMetatype>(
    from url: URL,
    as type: T.Type
  ) async throws -> T
}

extension HTTPSession {
  
  public func decodableJSONData<T: Decodable & SendableMetatype>(
    from url: URL,
    as type: T.Type
  ) async throws -> T {
    let data: Data
    let urlResponse: URLResponse
    do {
      (data, urlResponse) = try await self.data(from: url)
    } catch {
      throw HTTPSessionError.failedToMakeRequest(url: url, error: error)
    }
    
    guard let httpResponse = urlResponse as? HTTPURLResponse else {
      preconditionFailure("Expected a HTTPURLResponse, but instead got \(urlResponse)")
    }
    let acceptableStatusCodes: Range<Int> = 200..<300
    guard acceptableStatusCodes.contains(httpResponse.statusCode) else {
      throw HTTPSessionError.unacceptableStatusCode(url: url, response: httpResponse)
    }
    
    let decoded: T
    do {
      decoded = try JSONDecoder.freerooms.decode(T.self, from: data)
    } catch {
      throw HTTPSessionError.decodingFailed(url: url, data: data, type: T.self, error: error)
    }
    
    return decoded
  }
  
}

/// Errors that can occur when calling ``HTTPSession/decodableJSONData(from:as:)``
public enum HTTPSessionError: Error, LocalizedError {
  /// Failed to make the network request
  case failedToMakeRequest(url: URL, error: any Error)
  /// A response was received but was not one of the allowed status codes
  case unacceptableStatusCode(url: URL, response: HTTPURLResponse)
  /// The response could not be decoded into the desired type
  case decodingFailed(url: URL, data: Data, type: any ((Decodable & SendableMetatype).Type), error: any Error)
}

// MARK: - URLSession + HTTPSession

extension URLSession: HTTPSession { }
