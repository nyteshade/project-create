import SwiftUI

/// A reusable {{NAME}} component.
///
/// Provides a configurable, self-contained UI element that can
/// be used throughout the application.
///
/// ## Usage
///
/// ```swift
/// {{NAME}}()
/// ```
struct {{NAME}}: View {

  // MARK: - Environment

  /// The current color scheme (light/dark mode).
  @Environment(\.colorScheme) private var colorScheme

  // MARK: - Properties

  // TODO: Add configurable properties

  // MARK: - Initialization

  /// Creates a new {{NAME}}.
  init() {
    // TODO: Add initializer parameters
  }

  // MARK: - Body

  var body: some View {
    // TODO: Implement component view
    Text("{{NAME}}")
  }
}

// MARK: - Previews

#Preview("Default") {
  {{NAME}}()
    .padding()
}

#Preview("Dark Mode") {
  {{NAME}}()
    .padding()
    .preferredColorScheme(.dark)
}
