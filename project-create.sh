#!/usr/bin/env bash

# =============================================================================
# project-create
# =============================================================================
# A scaffolding tool for large-scale macOS SwiftUI applications.
#
# Creates and manages a modular project structure with scenes, components,
# services, and features following best practices for multi-window apps.
#
# Usage:
#   project-create init <ProjectName> [--bundle-id <id>]
#   project-create create scene <SceneName> [--with-menus] [--with-viewmodel]
#   project-create create component <ComponentName> [--in <Subfolder>]
#   project-create create service <ServiceName>
#   project-create create feature <FeatureName>
#
# Examples:
#   project-create init IconStamper --bundle-id com.example.iconstamper
#   project-create create scene Inspector --with-menus --with-viewmodel
#   project-create create component IconButton --in Buttons
#   project-create create service FileManager
#   project-create create feature LayerEditor
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# Configuration
# -----------------------------------------------------------------------------

SCRIPT_NAME="project-create"
VERSION="1.0.0"

# Default values
DEFAULT_BUNDLE_ID_PREFIX="com.example"
INDENT="  "  # 2-space indentation

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# -----------------------------------------------------------------------------
# Utility Functions
# -----------------------------------------------------------------------------

##
# Prints an informational message to stdout.
#
# @param $1 The message to print.
##
info() {
  echo -e "${BLUE}ℹ${NC} $1"
}

##
# Prints a success message to stdout.
#
# @param $1 The message to print.
##
success() {
  echo -e "${GREEN}✓${NC} $1"
}

##
# Prints a warning message to stderr.
#
# @param $1 The message to print.
##
warn() {
  echo -e "${YELLOW}⚠${NC} $1" >&2
}

##
# Prints an error message to stderr and exits.
#
# @param $1 The message to print.
# @param $2 Optional exit code (defaults to 1).
##
error() {
  echo -e "${RED}✗${NC} $1" >&2
  exit "${2:-1}"
}

##
# Prints usage information and exits.
##
usage() {
  cat << EOF
${SCRIPT_NAME} v${VERSION}
A scaffolding tool for large-scale macOS SwiftUI applications.

USAGE:
    ${SCRIPT_NAME} <command> [options]

COMMANDS:
    init <ProjectName>              Initialize a new project structure
        --bundle-id <id>            Bundle identifier (default: ${DEFAULT_BUNDLE_ID_PREFIX}.<name>)
        --output <path>             Output directory (default: ./<ProjectName>)

    create scene <SceneName>        Create a new scene with window
        --with-menus                Include menu commands file
        --with-viewmodel            Include a view model
        --with-toolbar              Include toolbar configuration

    create component <Name>         Create a reusable UI component
        --in <Subfolder>            Place in Components/<Subfolder>/

    create service <ServiceName>    Create a new service class

    create feature <FeatureName>    Create a complete feature module
        --with-viewmodel            Include view model (default: yes)
        --minimal                   Skip view model

    list                            List available templates

    help                            Show this help message

EXAMPLES:
    ${SCRIPT_NAME} init MyApp --bundle-id com.mycompany.myapp
    ${SCRIPT_NAME} create scene Inspector --with-menus
    ${SCRIPT_NAME} create component GradientButton --in Buttons
    ${SCRIPT_NAME} create service CloudSync
    ${SCRIPT_NAME} create feature DocumentEditor

EOF
  exit 0
}

##
# Ensures we're in a valid project directory.
# Checks for the presence of expected structure markers.
##
ensure_project_root() {
  if [[ ! -d "App" ]] || [[ ! -d "Scenes" ]]; then
    error "Not in a valid project root. Run from the directory containing App/ and Scenes/"
  fi
}

##
# Creates a directory if it doesn't exist.
#
# @param $1 The directory path to create.
##
ensure_dir() {
  if [[ ! -d "$1" ]]; then
    mkdir -p "$1"
    success "Created directory: $1"
  fi
}

##
# Creates a file with content, warning if it already exists.
#
# @param $1 The file path.
# @param $2 The file content.
##
create_file() {
  local filepath="$1"
  local content="$2"
  
  if [[ -f "$filepath" ]]; then
    warn "File already exists, skipping: $filepath"
    return 1
  fi
  
  echo "$content" > "$filepath"
  success "Created: $filepath"
  return 0
}

##
# Converts a name to a suitable identifier.
# Removes spaces and ensures PascalCase.
#
# @param $1 The name to convert.
##
to_identifier() {
  echo "$1" | sed 's/[^a-zA-Z0-9]//g'
}

##
# Converts PascalCase to snake_case.
#
# @param $1 The name to convert.
##
to_snake_case() {
  echo "$1" | sed 's/\([A-Z]\)/_\L\1/g' | sed 's/^_//'
}

# -----------------------------------------------------------------------------
# Template: App Entry Point
# -----------------------------------------------------------------------------

##
# Generates the main App.swift file content.
#
# @param $1 Project name.
##
template_app() {
  local name="$1"
  cat << EOF
import SwiftUI

/// Primary application entry point for ${name}.
///
/// Configures all available scenes and establishes the global
/// application state that coordinates between windows.
@main
struct ${name}App: App {

  /// Shared application state accessible across all scenes.
  @StateObject private var appState = AppState()

  /// Application delegate for handling lifecycle events
  /// and system-level integrations.
  @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

  var body: some Scene {
    MainScene(appState: appState)
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: App Delegate
# -----------------------------------------------------------------------------

##
# Generates the AppDelegate.swift file content.
#
# @param $1 Project name.
##
template_app_delegate() {
  local name="$1"
  cat << EOF
import AppKit
import SwiftUI

/// Application delegate for ${name}.
///
/// Handles application lifecycle events, system integrations,
/// and any AppKit-specific functionality that cannot be achieved
/// through pure SwiftUI.
final class AppDelegate: NSObject, NSApplicationDelegate {

  // MARK: - Lifecycle

  /// Called when the application has finished launching.
  ///
  /// Use this method to perform any final initialization after
  /// the app has been fully loaded but before user interaction.
  func applicationDidFinishLaunching(_ notification: Notification) {
    // Configure application-wide settings
  }

  /// Called when the application is about to terminate.
  ///
  /// Use this method to perform cleanup and save any pending state.
  func applicationWillTerminate(_ notification: Notification) {
    // Perform cleanup
  }

  /// Determines whether the application should terminate after
  /// the last window is closed.
  ///
  /// - Parameter sender: The application instance.
  /// - Returns: \`false\` to keep the app running, \`true\` to terminate.
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: App State
# -----------------------------------------------------------------------------

##
# Generates the AppState.swift file content.
#
# @param $1 Project name.
##
template_app_state() {
  local name="$1"
  cat << EOF
import SwiftUI
import Combine

/// Global application state coordinator for ${name}.
///
/// Manages shared state that needs to be accessible across multiple
/// windows and scenes. Acts as the single source of truth for
/// application-wide data and coordinates inter-window communication.
///
/// ## Usage
///
/// Access via \`@EnvironmentObject\` in views:
/// \`\`\`swift
/// @EnvironmentObject var appState: AppState
/// \`\`\`
///
/// Or via \`@ObservedObject\` in scenes and commands:
/// \`\`\`swift
/// @ObservedObject var appState: AppState
/// \`\`\`
final class AppState: ObservableObject {

  // MARK: - Published Properties

  /// Indicates whether the application is currently processing
  /// a long-running operation.
  @Published var isProcessing: Bool = false

  /// The most recently encountered error, if any.
  @Published var currentError: AppError?

  // MARK: - Window Management

  /// Opens a new window with the specified identifier.
  ///
  /// - Parameter id: The window group identifier to open.
  func openWindow(id: String) {
    // Implementation depends on your window management strategy
  }

  // MARK: - Error Handling

  /// Presents an error to the user.
  ///
  /// - Parameter error: The error to present.
  func presentError(_ error: Error) {
    currentError = AppError(underlying: error)
  }

  /// Clears the current error state.
  func clearError() {
    currentError = nil
  }
}

// MARK: - Supporting Types

/// A wrapper for presenting errors in the UI.
struct AppError: Identifiable {

  let id = UUID()
  let underlying: Error

  var localizedDescription: String {
    underlying.localizedDescription
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Window Identifiers
# -----------------------------------------------------------------------------

##
# Generates the WindowIdentifier.swift file content.
##
template_window_identifiers() {
  cat << EOF
import Foundation

/// Type-safe identifiers for application windows.
///
/// Use these constants when opening windows programmatically
/// or configuring \`WindowGroup\` scenes.
///
/// ## Usage
///
/// \`\`\`swift
/// WindowGroup("Main", id: WindowIdentifier.main) { ... }
///
/// openWindow(id: WindowIdentifier.inspector)
/// \`\`\`
enum WindowIdentifier {

  /// The primary application window.
  static let main = "main"

  /// The preferences/settings window.
  static let preferences = "preferences"
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Scene
# -----------------------------------------------------------------------------

##
# Generates a Scene definition file.
#
# @param $1 Scene name.
# @param $2 Whether to include menu commands ("true" or "false").
##
template_scene() {
  local name="$1"
  local with_menus="${2:-false}"
  local name_lower=$(echo "$name" | tr '[:upper:]' '[:lower:]')
  
  local commands_block=""
  if [[ "$with_menus" == "true" ]]; then
    commands_block="
    .commands {
      ${name}MenuCommands(appState: appState)
    }"
  fi

  cat << EOF
import SwiftUI

/// The ${name} scene configuration.
///
/// Manages the ${name} window including its appearance,
/// default size, and associated menu commands.
struct ${name}Scene: Scene {

  /// Shared application state for cross-window coordination.
  @ObservedObject var appState: AppState

  var body: some Scene {
    WindowGroup("${name}", id: WindowIdentifier.${name_lower}) {
      ${name}ContentView()
        .environmentObject(appState)
    }
    .windowStyle(.automatic)
    .windowToolbarStyle(.unified)
    .defaultSize(width: 800, height: 600)${commands_block}
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Scene Content View
# -----------------------------------------------------------------------------

##
# Generates a ContentView for a scene.
#
# @param $1 Scene name.
# @param $2 Whether to include a view model ("true" or "false").
##
template_scene_content_view() {
  local name="$1"
  local with_viewmodel="${2:-false}"
  
  local viewmodel_property=""
  local viewmodel_focused=""
  
  if [[ "$with_viewmodel" == "true" ]]; then
    viewmodel_property="
  /// The view model managing this view's state and logic.
  @StateObject private var viewModel = ${name}ViewModel()
"
    viewmodel_focused="
      .focusedSceneValue(\\.active${name}, viewModel)"
  fi

  cat << EOF
import SwiftUI

/// The root content view for the ${name} scene.
///
/// Provides the primary user interface for the ${name} window,
/// coordinating between child views and the scene's view model.
struct ${name}ContentView: View {

  /// Access to the global application state.
  @EnvironmentObject private var appState: AppState
${viewmodel_property}
  var body: some View {
    VStack {
      Text("${name}")
        .font(.largeTitle)

      // TODO: Add your content here
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)${viewmodel_focused}
  }
}

// MARK: - Previews

#Preview {
  ${name}ContentView()
    .environmentObject(AppState())
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Scene Menu Commands
# -----------------------------------------------------------------------------

##
# Generates menu commands for a scene.
#
# @param $1 Scene name.
##
template_scene_menu_commands() {
  local name="$1"

  cat << EOF
import SwiftUI

/// Menu bar commands specific to the ${name} window.
///
/// These commands are context-aware and respond to the current
/// state within the ${name} scene. They are only active when
/// a ${name} window has focus.
struct ${name}MenuCommands: Commands {

  /// Shared application state for coordinating actions.
  @ObservedObject var appState: AppState

  /// The view model of the currently focused ${name} window.
  @FocusedValue(\\.active${name}) private var viewModel

  var body: some Commands {
    CommandMenu("${name}") {
      Button("Refresh") {
        // TODO: Implement refresh action
      }
      .keyboardShortcut("r", modifiers: .command)
      .disabled(viewModel == nil)

      Divider()

      Button("Close ${name}") {
        // TODO: Implement close action
      }
      .keyboardShortcut("w", modifiers: .command)
    }
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Scene View Model
# -----------------------------------------------------------------------------

##
# Generates a view model for a scene.
#
# @param $1 Scene name.
##
template_scene_viewmodel() {
  local name="$1"

  cat << EOF
import SwiftUI
import Combine

/// View model for the ${name} scene.
///
/// Manages the state and business logic for the ${name} window,
/// providing a clean separation between the view and underlying data.
final class ${name}ViewModel: ObservableObject {

  // MARK: - Published Properties

  /// Indicates whether the view is currently loading data.
  @Published var isLoading: Bool = false

  /// The current error state, if any.
  @Published var error: Error?

  // MARK: - Private Properties

  /// Set of cancellables for managing Combine subscriptions.
  private var cancellables = Set<AnyCancellable>()

  // MARK: - Initialization

  /// Creates a new ${name} view model.
  init() {
    setupBindings()
  }

  // MARK: - Setup

  /// Configures reactive bindings and subscriptions.
  private func setupBindings() {
    // TODO: Set up any Combine pipelines
  }

  // MARK: - Actions

  /// Refreshes the view's data.
  func refresh() {
    isLoading = true
    // TODO: Implement refresh logic
    isLoading = false
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Focused Value Extension
# -----------------------------------------------------------------------------

##
# Generates a focused value key and extension for a scene.
#
# @param $1 Scene name.
##
template_focused_value() {
  local name="$1"

  cat << EOF
import SwiftUI

/// Focused value key for tracking the active ${name} view model.
struct Active${name}Key: FocusedValueKey {
  typealias Value = ${name}ViewModel
}

extension FocusedValues {

  /// The view model of the currently focused ${name} window.
  var active${name}: ${name}ViewModel? {
    get { self[Active${name}Key.self] }
    set { self[Active${name}Key.self] = newValue }
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Component
# -----------------------------------------------------------------------------

##
# Generates a reusable UI component.
#
# @param $1 Component name.
##
template_component() {
  local name="$1"

  cat << EOF
import SwiftUI

/// A reusable ${name} component.
///
/// Provides a configurable, self-contained UI element that can
/// be used throughout the application.
///
/// ## Usage
///
/// \`\`\`swift
/// ${name}()
/// \`\`\`
struct ${name}: View {

  // MARK: - Environment

  /// The current color scheme (light/dark mode).
  @Environment(\\.colorScheme) private var colorScheme

  // MARK: - Properties

  // TODO: Add configurable properties

  // MARK: - Initialization

  /// Creates a new ${name}.
  init() {
    // TODO: Add initializer parameters
  }

  // MARK: - Body

  var body: some View {
    // TODO: Implement component view
    Text("${name}")
  }
}

// MARK: - Previews

#Preview("Default") {
  ${name}()
    .padding()
}

#Preview("Dark Mode") {
  ${name}()
    .padding()
    .preferredColorScheme(.dark)
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Service
# -----------------------------------------------------------------------------

##
# Generates a service class.
#
# @param $1 Service name.
##
template_service() {
  local name="$1"

  cat << EOF
import Foundation
import Combine

/// Provides ${name} functionality for the application.
///
/// This service encapsulates business logic and data operations
/// related to ${name}, maintaining a clean separation from UI code.
///
/// ## Usage
///
/// Access the shared instance:
/// \`\`\`swift
/// let service = ${name}Service.shared
/// \`\`\`
///
/// Or inject as a dependency:
/// \`\`\`swift
/// init(${name,}Service: ${name}Service = .shared) { ... }
/// \`\`\`
final class ${name}Service: ObservableObject {

  // MARK: - Shared Instance

  /// The shared service instance.
  static let shared = ${name}Service()

  // MARK: - Published Properties

  /// Indicates whether the service is currently performing an operation.
  @Published private(set) var isProcessing: Bool = false

  // MARK: - Private Properties

  /// Queue for serializing operations.
  private let queue = DispatchQueue(
    label: "com.app.${name}Service",
    qos: .userInitiated
  )

  /// Set of active Combine subscriptions.
  private var cancellables = Set<AnyCancellable>()

  // MARK: - Initialization

  /// Creates a new ${name} service instance.
  ///
  /// Prefer using \`${name}Service.shared\` unless you need
  /// a separate instance for testing.
  init() {
    // TODO: Perform any setup
  }

  // MARK: - Public Methods

  // TODO: Add service methods
}

// MARK: - Errors

/// Errors that can occur during ${name} operations.
enum ${name}ServiceError: LocalizedError {

  /// An unknown error occurred.
  case unknown

  var errorDescription: String? {
    switch self {
    case .unknown:
      return "An unknown error occurred."
    }
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Feature
# -----------------------------------------------------------------------------

##
# Generates feature view.
#
# @param $1 Feature name.
# @param $2 Whether to include view model ("true" or "false").
##
template_feature_view() {
  local name="$1"
  local with_viewmodel="${2:-true}"
  
  local viewmodel_property=""
  
  if [[ "$with_viewmodel" == "true" ]]; then
    viewmodel_property="
  /// The view model managing this feature's state.
  @StateObject private var viewModel = ${name}ViewModel()
"
  fi

  cat << EOF
import SwiftUI

/// The primary view for the ${name} feature.
///
/// Provides the user interface for ${name} functionality,
/// coordinating between child views and the feature's view model.
struct ${name}View: View {

  // MARK: - Environment

  @EnvironmentObject private var appState: AppState
${viewmodel_property}
  // MARK: - Body

  var body: some View {
    VStack {
      Text("${name}")
      // TODO: Implement feature view
    }
  }
}

// MARK: - Previews

#Preview {
  ${name}View()
    .environmentObject(AppState())
}
EOF
}

##
# Generates feature view model.
#
# @param $1 Feature name.
##
template_feature_viewmodel() {
  local name="$1"

  cat << EOF
import SwiftUI
import Combine

/// View model for the ${name} feature.
///
/// Manages state and business logic for the ${name} feature,
/// providing a reactive interface for the view layer.
final class ${name}ViewModel: ObservableObject {

  // MARK: - Published Properties

  /// Indicates whether the feature is loading data.
  @Published var isLoading: Bool = false

  /// The current error state.
  @Published var error: Error?

  // MARK: - Private Properties

  private var cancellables = Set<AnyCancellable>()

  // MARK: - Initialization

  init() {
    setupBindings()
  }

  // MARK: - Setup

  private func setupBindings() {
    // TODO: Configure Combine pipelines
  }

  // MARK: - Actions

  // TODO: Add feature actions
}
EOF
}

##
# Generates feature model.
#
# @param $1 Feature name.
##
template_feature_model() {
  local name="$1"

  cat << EOF
import Foundation

/// Data model for the ${name} feature.
///
/// Represents the core data structure used within the ${name}
/// feature module.
struct ${name}Model: Identifiable, Codable, Hashable {

  /// Unique identifier for this instance.
  let id: UUID

  // TODO: Add model properties

  /// Creates a new ${name} model.
  init(id: UUID = UUID()) {
    self.id = id
  }
}
EOF
}

# -----------------------------------------------------------------------------
# Template: Main Scene (Initial)
# -----------------------------------------------------------------------------

##
# Generates the initial Main scene for a new project.
#
# @param $1 Project name.
##
template_main_scene() {
  local name="$1"
  
  cat << EOF
import SwiftUI

/// The primary application scene.
///
/// Manages the main application window including its appearance,
/// toolbar configuration, and associated menu commands.
struct MainScene: Scene {

  /// Shared application state for cross-window coordination.
  @ObservedObject var appState: AppState

  var body: some Scene {
    WindowGroup("${name}", id: WindowIdentifier.main) {
      MainContentView()
        .environmentObject(appState)
    }
    .windowStyle(.automatic)
    .windowToolbarStyle(.unified)
    .defaultSize(width: 900, height: 600)
    .commands {
      MainMenuCommands(appState: appState)
    }
  }
}
EOF
}

##
# Generates the Main content view.
#
# @param $1 Project name.
##
template_main_content_view() {
  local name="$1"

  cat << EOF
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
        Text("Welcome to ${name}")
          .font(.largeTitle)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .focusedSceneValue(\\.activeMain, viewModel)
  }
}

// MARK: - Previews

#Preview {
  MainContentView()
    .environmentObject(AppState())
}
EOF
}

##
# Generates the Main menu commands.
##
template_main_menu_commands() {
  cat << EOF
import SwiftUI

/// Menu bar commands for the main application window.
///
/// These commands provide the primary application functionality
/// and are context-aware based on the current selection and state.
struct MainMenuCommands: Commands {

  /// Shared application state for coordinating actions.
  @ObservedObject var appState: AppState

  /// The view model of the currently focused main window.
  @FocusedValue(\\.activeMain) private var viewModel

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
EOF
}

##
# Generates the Main view model.
##
template_main_viewmodel() {
  cat << EOF
import SwiftUI
import Combine

/// View model for the main application window.
///
/// Manages the state and business logic for the primary interface,
/// including document management, selection state, and undo/redo.
final class MainViewModel: ObservableObject {

  // MARK: - Published Properties

  /// Indicates whether the view is currently loading.
  @Published var isLoading: Bool = false

  /// The currently selected item identifiers.
  @Published var selection: Set<UUID> = []

  // MARK: - Private Properties

  private var cancellables = Set<AnyCancellable>()

  // MARK: - Initialization

  init() {
    setupBindings()
  }

  // MARK: - Setup

  private func setupBindings() {
    // TODO: Set up reactive bindings
  }

  // MARK: - Actions

  /// Creates a new document.
  func newDocument() {
    // TODO: Implement
  }
}
EOF
}

##
# Generates the Main focused value extension.
##
template_main_focused_value() {
  cat << EOF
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
EOF
}

# -----------------------------------------------------------------------------
# Command: init
# -----------------------------------------------------------------------------

##
# Initializes a new project structure.
#
# @param $1 Project name.
# @param $@ Additional options.
##
cmd_init() {
  local name=""
  local bundle_id=""
  local output_dir=""
  
  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --bundle-id)
        bundle_id="$2"
        shift 2
        ;;
      --output)
        output_dir="$2"
        shift 2
        ;;
      -*)
        error "Unknown option: $1"
        ;;
      *)
        if [[ -z "$name" ]]; then
          name="$1"
        else
          error "Unexpected argument: $1"
        fi
        shift
        ;;
    esac
  done
  
  # Validate
  if [[ -z "$name" ]]; then
    error "Project name is required. Usage: ${SCRIPT_NAME} init <ProjectName>"
  fi
  
  name=$(to_identifier "$name")
  bundle_id="${bundle_id:-${DEFAULT_BUNDLE_ID_PREFIX}.$(echo "$name" | tr '[:upper:]' '[:lower:]')}"
  output_dir="${output_dir:-./${name}}"
  
  info "Creating project: ${name}"
  info "Bundle ID: ${bundle_id}"
  info "Output: ${output_dir}"
  echo
  
  # Create directory structure
  ensure_dir "${output_dir}"
  cd "${output_dir}"
  
  # App
  ensure_dir "App"
  create_file "App/${name}App.swift" "$(template_app "$name")"
  create_file "App/AppDelegate.swift" "$(template_app_delegate "$name")"
  create_file "App/AppState.swift" "$(template_app_state "$name")"
  create_file "App/WindowIdentifier.swift" "$(template_window_identifiers)"
  
  # Scenes
  ensure_dir "Scenes/Main/ViewModels"
  create_file "Scenes/Main/MainScene.swift" "$(template_main_scene "$name")"
  create_file "Scenes/Main/MainContentView.swift" "$(template_main_content_view "$name")"
  create_file "Scenes/Main/MainMenuCommands.swift" "$(template_main_menu_commands)"
  create_file "Scenes/Main/ViewModels/MainViewModel.swift" "$(template_main_viewmodel)"
  create_file "Scenes/Main/ViewModels/MainFocusedValue.swift" "$(template_main_focused_value)"
  
  # Features (empty)
  ensure_dir "Features"
  create_file "Features/.gitkeep" ""
  
  # Components
  ensure_dir "Components/Buttons"
  ensure_dir "Components/Panels"
  ensure_dir "Components/Controls"
  ensure_dir "Components/Modifiers"
  create_file "Components/.gitkeep" ""
  
  # Services
  ensure_dir "Services"
  create_file "Services/.gitkeep" ""
  
  # Models
  ensure_dir "Models"
  create_file "Models/.gitkeep" ""
  
  # Utilities
  ensure_dir "Utilities/Extensions"
  ensure_dir "Utilities/Helpers"
  create_file "Utilities/.gitkeep" ""
  
  # Resources
  ensure_dir "Resources"
  create_file "Resources/.gitkeep" ""
  
  echo
  success "Project ${name} created successfully!"
  echo
  info "Next steps:"
  echo "  1. cd ${output_dir}"
  echo "  2. Create an Xcode project and add these files"
  echo "  3. Use '${SCRIPT_NAME} create' to add scenes, components, etc."
}

# -----------------------------------------------------------------------------
# Command: create scene
# -----------------------------------------------------------------------------

##
# Creates a new scene with associated files.
#
# @param $1 Scene name.
# @param $@ Additional options.
##
cmd_create_scene() {
  local name=""
  local with_menus="false"
  local with_viewmodel="true"
  local with_toolbar="false"
  
  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --with-menus)
        with_menus="true"
        shift
        ;;
      --with-viewmodel)
        with_viewmodel="true"
        shift
        ;;
      --no-viewmodel)
        with_viewmodel="false"
        shift
        ;;
      --with-toolbar)
        with_toolbar="true"
        shift
        ;;
      -*)
        error "Unknown option: $1"
        ;;
      *)
        if [[ -z "$name" ]]; then
          name="$1"
        else
          error "Unexpected argument: $1"
        fi
        shift
        ;;
    esac
  done
  
  # Validate
  if [[ -z "$name" ]]; then
    error "Scene name is required. Usage: ${SCRIPT_NAME} create scene <SceneName>"
  fi
  
  ensure_project_root
  
  name=$(to_identifier "$name")
  local name_lower=$(echo "$name" | tr '[:upper:]' '[:lower:]')
  local scene_dir="Scenes/${name}"
  
  info "Creating scene: ${name}"
  echo
  
  # Create scene directory
  ensure_dir "${scene_dir}"
  
  # Create scene files
  create_file "${scene_dir}/${name}Scene.swift" "$(template_scene "$name" "$with_menus")"
  create_file "${scene_dir}/${name}ContentView.swift" "$(template_scene_content_view "$name" "$with_viewmodel")"
  
  if [[ "$with_menus" == "true" ]]; then
    create_file "${scene_dir}/${name}MenuCommands.swift" "$(template_scene_menu_commands "$name")"
  fi
  
  if [[ "$with_viewmodel" == "true" ]]; then
    ensure_dir "${scene_dir}/ViewModels"
    create_file "${scene_dir}/ViewModels/${name}ViewModel.swift" "$(template_scene_viewmodel "$name")"
    create_file "${scene_dir}/ViewModels/${name}FocusedValue.swift" "$(template_focused_value "$name")"
  fi
  
  # Update WindowIdentifier.swift
  local window_id_file="App/WindowIdentifier.swift"
  if [[ -f "$window_id_file" ]]; then
    if ! grep -q "static let ${name_lower}" "$window_id_file"; then
      # Add new identifier before the closing brace
      # Create the new content
      local new_entry="\\
  /// The ${name} window.\\
  static let ${name_lower} = \"${name_lower}\""
      
      # Use a temp file for portability across macOS and Linux
      local tmp_file=$(mktemp)
      sed "s/^}$/${new_entry}\\
}/" "$window_id_file" > "$tmp_file" && mv "$tmp_file" "$window_id_file"
      success "Updated WindowIdentifier.swift with '${name_lower}'"
    fi
  fi
  
  echo
  success "Scene ${name} created successfully!"
  echo
  info "Don't forget to:"
  echo "  1. Add ${name}Scene to your App's body"
  echo "  2. Import any required dependencies"
}

# -----------------------------------------------------------------------------
# Command: create component
# -----------------------------------------------------------------------------

##
# Creates a new reusable component.
#
# @param $1 Component name.
# @param $@ Additional options.
##
cmd_create_component() {
  local name=""
  local subfolder=""
  
  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --in)
        subfolder="$2"
        shift 2
        ;;
      -*)
        error "Unknown option: $1"
        ;;
      *)
        if [[ -z "$name" ]]; then
          name="$1"
        else
          error "Unexpected argument: $1"
        fi
        shift
        ;;
    esac
  done
  
  # Validate
  if [[ -z "$name" ]]; then
    error "Component name is required. Usage: ${SCRIPT_NAME} create component <ComponentName>"
  fi
  
  ensure_project_root
  
  name=$(to_identifier "$name")
  
  local component_dir="Components"
  if [[ -n "$subfolder" ]]; then
    component_dir="Components/${subfolder}"
  fi
  
  info "Creating component: ${name}"
  if [[ -n "$subfolder" ]]; then
    info "Location: ${component_dir}/"
  fi
  echo
  
  ensure_dir "$component_dir"
  create_file "${component_dir}/${name}.swift" "$(template_component "$name")"
  
  echo
  success "Component ${name} created successfully!"
}

# -----------------------------------------------------------------------------
# Command: create service
# -----------------------------------------------------------------------------

##
# Creates a new service class.
#
# @param $1 Service name.
##
cmd_create_service() {
  local name=""
  
  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -*)
        error "Unknown option: $1"
        ;;
      *)
        if [[ -z "$name" ]]; then
          name="$1"
        else
          error "Unexpected argument: $1"
        fi
        shift
        ;;
    esac
  done
  
  # Validate
  if [[ -z "$name" ]]; then
    error "Service name is required. Usage: ${SCRIPT_NAME} create service <ServiceName>"
  fi
  
  ensure_project_root
  
  name=$(to_identifier "$name")
  
  info "Creating service: ${name}Service"
  echo
  
  ensure_dir "Services"
  create_file "Services/${name}Service.swift" "$(template_service "$name")"
  
  echo
  success "Service ${name}Service created successfully!"
}

# -----------------------------------------------------------------------------
# Command: create feature
# -----------------------------------------------------------------------------

##
# Creates a complete feature module.
#
# @param $1 Feature name.
# @param $@ Additional options.
##
cmd_create_feature() {
  local name=""
  local with_viewmodel="true"
  
  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --with-viewmodel)
        with_viewmodel="true"
        shift
        ;;
      --minimal)
        with_viewmodel="false"
        shift
        ;;
      -*)
        error "Unknown option: $1"
        ;;
      *)
        if [[ -z "$name" ]]; then
          name="$1"
        else
          error "Unexpected argument: $1"
        fi
        shift
        ;;
    esac
  done
  
  # Validate
  if [[ -z "$name" ]]; then
    error "Feature name is required. Usage: ${SCRIPT_NAME} create feature <FeatureName>"
  fi
  
  ensure_project_root
  
  name=$(to_identifier "$name")
  local feature_dir="Features/${name}"
  
  info "Creating feature: ${name}"
  echo
  
  ensure_dir "${feature_dir}/Views"
  ensure_dir "${feature_dir}/Models"
  
  create_file "${feature_dir}/Views/${name}View.swift" "$(template_feature_view "$name" "$with_viewmodel")"
  create_file "${feature_dir}/Models/${name}Model.swift" "$(template_feature_model "$name")"
  
  if [[ "$with_viewmodel" == "true" ]]; then
    ensure_dir "${feature_dir}/ViewModels"
    create_file "${feature_dir}/ViewModels/${name}ViewModel.swift" "$(template_feature_viewmodel "$name")"
  fi
  
  echo
  success "Feature ${name} created successfully!"
}

# -----------------------------------------------------------------------------
# Command: list
# -----------------------------------------------------------------------------

##
# Lists available templates and current structure.
##
cmd_list() {
  cat << EOF
Available templates:

  Scenes:
    create scene <Name>              Basic scene with content view
    create scene <Name> --with-menus Include menu commands
    create scene <Name> --with-viewmodel (default) Include view model

  Components:
    create component <Name>          Basic reusable component
    create component <Name> --in <Folder>  Place in subfolder

  Services:
    create service <Name>            Service class with shared instance

  Features:
    create feature <Name>            Complete feature module
    create feature <Name> --minimal  Without view model

Current structure (if in project):
EOF

  if [[ -d "Scenes" ]]; then
    echo
    echo "Scenes:"
    for dir in Scenes/*/; do
      if [[ -d "$dir" ]]; then
        echo "  - $(basename "$dir")"
      fi
    done
  fi
  
  if [[ -d "Components" ]]; then
    echo
    echo "Components:"
    find Components -name "*.swift" -type f 2>/dev/null | while read -r file; do
      echo "  - ${file#Components/}"
    done
  fi
  
  if [[ -d "Services" ]]; then
    echo
    echo "Services:"
    find Services -name "*.swift" -type f 2>/dev/null | while read -r file; do
      echo "  - $(basename "$file" .swift)"
    done
  fi
  
  if [[ -d "Features" ]]; then
    echo
    echo "Features:"
    for dir in Features/*/; do
      if [[ -d "$dir" ]]; then
        echo "  - $(basename "$dir")"
      fi
    done
  fi
}

# -----------------------------------------------------------------------------
# Main Entry Point
# -----------------------------------------------------------------------------

main() {
  if [[ $# -eq 0 ]]; then
    usage
  fi
  
  local command="$1"
  shift
  
  case "$command" in
    init)
      cmd_init "$@"
      ;;
    create)
      if [[ $# -eq 0 ]]; then
        error "Create what? Usage: ${SCRIPT_NAME} create <scene|component|service|feature> <Name>"
      fi
      local type="$1"
      shift
      case "$type" in
        scene)
          cmd_create_scene "$@"
          ;;
        component)
          cmd_create_component "$@"
          ;;
        service)
          cmd_create_service "$@"
          ;;
        feature)
          cmd_create_feature "$@"
          ;;
        *)
          error "Unknown type: ${type}. Valid types: scene, component, service, feature"
          ;;
      esac
      ;;
    list)
      cmd_list
      ;;
    help|--help|-h)
      usage
      ;;
    version|--version|-v)
      echo "${SCRIPT_NAME} v${VERSION}"
      ;;
    *)
      error "Unknown command: ${command}. Run '${SCRIPT_NAME} help' for usage."
      ;;
  esac
}

main "$@"
