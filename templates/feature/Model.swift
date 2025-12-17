import Foundation

/// Data model for the {{NAME}} feature.
///
/// Represents the core data structure used within the {{NAME}}
/// feature module.
struct {{NAME}}Model: Identifiable, Codable, Hashable {

  /// Unique identifier for this instance.
  let id: UUID

  // TODO: Add model properties

  /// Creates a new {{NAME}} model.
  init(id: UUID = UUID()) {
    self.id = id
  }
}
