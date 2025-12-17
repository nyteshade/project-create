import AppKit
import SwiftUI

/// Application delegate for {{PROJECT_NAME}}.
///
/// Handles application lifecycle events, system integrations,
/// and any AppKit-specific functionality that cannot be achieved
/// through pure SwiftUI.
final class AppDelegate: NSObject, NSApplicationDelegate {

  // MARK: - Lifecycle

  /// Called when the application has finished launching.
  ///
  /// Use this method to perform any final initialization after
  /// the app has been fully loaded but before user interaction.
  func applicationDidFinishLaunching(_ notification: Notification) {
    // Configure application-wide settings
  }

  /// Called when the application is about to terminate.
  ///
  /// Use this method to perform cleanup and save any pending state.
  func applicationWillTerminate(_ notification: Notification) {
    // Perform cleanup
  }

  /// Determines whether the application should terminate after
  /// the last window is closed.
  ///
  /// - Parameter sender: The application instance.
  /// - Returns: `false` to keep the app running, `true` to terminate.
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }
}
