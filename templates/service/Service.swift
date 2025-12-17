import Foundation
import Combine

/// Provides {{NAME}} functionality for the application.
///
/// This service encapsulates business logic and data operations
/// related to {{NAME}}, maintaining a clean separation from UI code.
///
/// ## Usage
///
/// Access the shared instance:
/// ```swift
/// let service = {{NAME}}Service.shared
/// ```
///
/// Or inject as a dependency:
/// ```swift
/// init({{NAME_LOWER}}Service: {{NAME}}Service = .shared) { ... }
/// ```
final class {{NAME}}Service: ObservableObject {

  // MARK: - Shared Instance

  /// The shared service instance.
  static let shared = {{NAME}}Service()

  // MARK: - Published Properties

  /// Indicates whether the service is currently performing an operation.
  @Published private(set) var isProcessing: Bool = false

  // MARK: - Private Properties

  /// Queue for serializing operations.
  private let queue = DispatchQueue(
    label: "com.app.{{NAME}}Service",
    qos: .userInitiated
  )

  /// Set of active Combine subscriptions.
  private var cancellables = Set<AnyCancellable>()

  // MARK: - Initialization

  /// Creates a new {{NAME}} service instance.
  ///
  /// Prefer using `{{NAME}}Service.shared` unless you need
  /// a separate instance for testing.
  init() {
    // TODO: Perform any setup
  }

  // MARK: - Public Methods

  // TODO: Add service methods
}

// MARK: - Errors

/// Errors that can occur during {{NAME}} operations.
enum {{NAME}}ServiceError: LocalizedError {

  /// An unknown error occurred.
  case unknown

  var errorDescription: String? {
    switch self {
    case .unknown:
      return "An unknown error occurred."
    }
  }
}
