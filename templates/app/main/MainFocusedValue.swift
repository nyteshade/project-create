import SwiftUI

/// Focused value key for tracking the active main window view model.
struct ActiveMainKey: FocusedValueKey {
  typealias Value = MainViewModel
}

extension FocusedValues {

  /// The view model of the currently focused main window.
  var activeMain: MainViewModel? {
    get { self[ActiveMainKey.self] }
    set { self[ActiveMainKey.self] = newValue }
  }
}
