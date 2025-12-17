import Foundation

/// Type-safe identifiers for application windows.
///
/// Use these constants when opening windows programmatically
/// or configuring `WindowGroup` scenes.
///
/// ## Usage
///
/// ```swift
/// WindowGroup("Main", id: WindowIdentifier.main) { ... }
///
/// openWindow(id: WindowIdentifier.inspector)
/// ```
enum WindowIdentifier {

  /// The primary application window.
  static let main = "main"

  /// The preferences/settings window.
  static let preferences = "preferences"
}
