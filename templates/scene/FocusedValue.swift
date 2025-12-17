import SwiftUI

/// Focused value key for tracking the active {{NAME}} view model.
struct Active{{NAME}}Key: FocusedValueKey {
  typealias Value = {{NAME}}ViewModel
}

extension FocusedValues {

  /// The view model of the currently focused {{NAME}} window.
  var active{{NAME}}: {{NAME}}ViewModel? {
    get { self[Active{{NAME}}Key.self] }
    set { self[Active{{NAME}}Key.self] = newValue }
  }
}
