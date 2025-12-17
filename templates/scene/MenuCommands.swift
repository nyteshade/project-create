import SwiftUI

/// Menu bar commands specific to the {{NAME}} window.
///
/// These commands are context-aware and respond to the current
/// state within the {{NAME}} scene. They are only active when
/// a {{NAME}} window has focus.
struct {{NAME}}MenuCommands: Commands {

  /// Shared application state for coordinating actions.
  @ObservedObject var appState: AppState

  /// The view model of the currently focused {{NAME}} window.
  @FocusedValue(\.active{{NAME}}) private var viewModel

  var body: some Commands {
    CommandMenu("{{NAME}}") {
      Button("Refresh") {
        // TODO: Implement refresh action
      }
      .keyboardShortcut("r", modifiers: .command)
      .disabled(viewModel == nil)

      Divider()

      Button("Close {{NAME}}") {
        // TODO: Implement close action
      }
      .keyboardShortcut("w", modifiers: .command)
    }
  }
}
