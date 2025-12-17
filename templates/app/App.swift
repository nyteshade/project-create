import SwiftUI

/// Primary application entry point for {{PROJECT_NAME}}.
///
/// Configures all available scenes and establishes the global
/// application state that coordinates between windows.
@main
struct {{PROJECT_NAME}}App: App {

  /// Shared application state accessible across all scenes.
  @StateObject private var appState = AppState()

  /// Application delegate for handling lifecycle events
  /// and system-level integrations.
  @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

  var body: some Scene {
    MainScene(appState: appState)
  }
}
