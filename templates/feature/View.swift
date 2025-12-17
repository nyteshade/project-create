import SwiftUI

/// The primary view for the {{NAME}} feature.
///
/// Provides the user interface for {{NAME}} functionality,
/// coordinating between child views and the feature's view model.
struct {{NAME}}View: View {

  // MARK: - Environment

  @EnvironmentObject private var appState: AppState

{{#WITH_VIEWMODEL}}
  /// The view model managing this feature's state.
  @StateObject private var viewModel = {{NAME}}ViewModel()

{{/WITH_VIEWMODEL}}
  // MARK: - Body

  var body: some View {
    VStack {
      Text("{{NAME}}")
      // TODO: Implement feature view
    }
  }
}

// MARK: - Previews

#Preview {
  {{NAME}}View()
    .environmentObject(AppState())
}
