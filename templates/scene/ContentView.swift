import SwiftUI

/// The root content view for the {{NAME}} scene.
///
/// Provides the primary user interface for the {{NAME}} window,
/// coordinating between child views and the scene's view model.
struct {{NAME}}ContentView: View {

  /// Access to the global application state.
  @EnvironmentObject private var appState: AppState

{{#WITH_VIEWMODEL}}
  /// The view model managing this view's state and logic.
  @StateObject private var viewModel = {{NAME}}ViewModel()

{{/WITH_VIEWMODEL}}
  var body: some View {
    VStack {
      Text("{{NAME}}")
        .font(.largeTitle)

      // TODO: Add your content here
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
{{#WITH_VIEWMODEL}}
    .focusedSceneValue(\.active{{NAME}}, viewModel)
{{/WITH_VIEWMODEL}}
  }
}

// MARK: - Previews

#Preview {
  {{NAME}}ContentView()
    .environmentObject(AppState())
}
