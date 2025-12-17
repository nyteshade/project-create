import SwiftUI

/// The primary application scene.
///
/// Manages the main application window including its appearance,
/// toolbar configuration, and associated menu commands.
struct MainScene: Scene {

  /// Shared application state for cross-window coordination.
  @ObservedObject var appState: AppState

  var body: some Scene {
    WindowGroup("{{PROJECT_NAME}}", id: WindowIdentifier.main) {
      MainContentView()
        .environmentObject(appState)
    }
    .windowStyle(.automatic)
    .windowToolbarStyle(.unified)
    .defaultSize(width: 900, height: 600)
    .commands {
      MainMenuCommands(appState: appState)
    }
  }
}
