import SwiftUI

/// The {{NAME}} scene configuration.
///
/// Manages the {{NAME}} window including its appearance,
/// default size, and associated menu commands.
struct {{NAME}}Scene: Scene {

  /// Shared application state for cross-window coordination.
  @ObservedObject var appState: AppState

  var body: some Scene {
    WindowGroup("{{NAME}}", id: WindowIdentifier.{{NAME_LOWER}}) {
      {{NAME}}ContentView()
        .environmentObject(appState)
    }
    .windowStyle(.automatic)
    .windowToolbarStyle(.unified)
    .defaultSize(width: 800, height: 600)
{{#WITH_MENUS}}
    .commands {
      {{NAME}}MenuCommands(appState: appState)
    }
{{/WITH_MENUS}}
  }
}
