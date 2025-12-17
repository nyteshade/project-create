import SwiftUI

/// Menu bar commands for the main application window.
///
/// These commands provide the primary application functionality
/// and are context-aware based on the current selection and state.
struct MainMenuCommands: Commands {

  /// Shared application state for coordinating actions.
  @ObservedObject var appState: AppState

  /// The view model of the currently focused main window.
  @FocusedValue(\.activeMain) private var viewModel

  var body: some Commands {
    // Replace the standard New menu item
    CommandGroup(replacing: .newItem) {
      Button("New Document") {
        // TODO: Implement new document
      }
      .keyboardShortcut("n", modifiers: .command)
    }

    // Add a custom menu
    CommandMenu("Edit") {
      Button("Undo") {
        // TODO: Implement undo
      }
      .keyboardShortcut("z", modifiers: .command)
      .disabled(viewModel == nil)

      Button("Redo") {
        // TODO: Implement redo
      }
      .keyboardShortcut("z", modifiers: [.command, .shift])
      .disabled(viewModel == nil)
    }
  }
}
