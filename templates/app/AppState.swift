import SwiftUI
import Combine

/// Global application state coordinator for {{PROJECT_NAME}}.
///
/// Manages shared state that needs to be accessible across multiple
/// windows and scenes. Acts as the single source of truth for
/// application-wide data and coordinates inter-window communication.
///
/// ## Usage
///
/// Access via `@EnvironmentObject` in views:
/// ```swift
/// @EnvironmentObject var appState: AppState
/// ```
///
/// Or via `@ObservedObject` in scenes and commands:
/// ```swift
/// @ObservedObject var appState: AppState
/// ```
final class AppState: ObservableObject {

  // MARK: - Published Properties

  /// Indicates whether the application is currently processing
  /// a long-running operation.
  @Published var isProcessing: Bool = false

  /// The most recently encountered error, if any.
  @Published var currentError: AppError?

  // MARK: - Window Management

  /// Opens a new window with the specified identifier.
  ///
  /// - Parameter id: The window group identifier to open.
  func openWindow(id: String) {
    // Implementation depends on your window management strategy
  }

  // MARK: - Error Handling

  /// Presents an error to the user.
  ///
  /// - Parameter error: The error to present.
  func presentError(_ error: Error) {
    currentError = AppError(underlying: error)
  }

  /// Clears the current error state.
  func clearError() {
    currentError = nil
  }
}

// MARK: - Supporting Types

/// A wrapper for presenting errors in the UI.
struct AppError: Identifiable {

  let id = UUID()
  let underlying: Error

  var localizedDescription: String {
    underlying.localizedDescription
  }
}
