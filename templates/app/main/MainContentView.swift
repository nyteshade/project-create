import SwiftUI

/// The root content view for the main application window.
///
/// Provides the primary user interface, coordinating between
/// the sidebar, content area, and inspector panels.
struct MainContentView: View {

  /// Access to the global application state.
  @EnvironmentObject private var appState: AppState

  /// The view model managing the main window's state.
  @StateObject private var viewModel = MainViewModel()

  var body: some View {
    NavigationSplitView {
      // Sidebar
      List {
        Text("Sidebar")
      }
      .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
    } detail: {
      // Main content area
      VStack {
        Text("Welcome to {{PROJECT_NAME}}")
          .font(.largeTitle)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .focusedSceneValue(\.activeMain, viewModel)
  }
}

// MARK: - Previews

#Preview {
  MainContentView()
    .environmentObject(AppState())
}
