#!/usr/bin/env bash

# =============================================================================
# project-create
# =============================================================================
# A scaffolding tool for large-scale macOS SwiftUI applications.
#
# Creates and manages a modular project structure with scenes, components,
# services, and features following best practices for multi-window apps.
#
# Templates are stored externally for easy customization. The script searches
# for templates in the following order:
#   1. .project-create/templates/ (project-local overrides)
#   2. ~/.config/project-create/templates/ (user overrides)
#   3. <script_dir>/templates/ (bundled defaults)
#
# Usage:
#   project-create init <ProjectName> [--xcode] [--bundle-id <id>]
#   project-create create scene <SceneName> [--with-menus] [--with-viewmodel]
#   project-create create component <ComponentName> [--in <Subfolder>]
#   project-create create service <ServiceName>
#   project-create create feature <FeatureName>
#
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# Configuration
# -----------------------------------------------------------------------------

SCRIPT_NAME="project-create"
VERSION="2.2.0"

# Resolve script directory (properly follows symlinks)
resolve_script_dir() {
  local source="${BASH_SOURCE[0]}"
  
  # Resolve symlinks to find the actual script location
  while [[ -L "$source" ]]; do
    local dir="$(cd -P "$(dirname "$source")" && pwd)"
    source="$(readlink "$source")"
    # Handle relative symlinks
    [[ "$source" != /* ]] && source="$dir/$source"
  done
  
  cd -P "$(dirname "$source")" && pwd
}

SCRIPT_DIR="$(resolve_script_dir)"

# Template search paths (in priority order)
LOCAL_TEMPLATES=".project-create/templates"
USER_TEMPLATES="${HOME}/.config/project-create/templates"
BUNDLED_TEMPLATES="${SCRIPT_DIR}/templates"

# Default values
DEFAULT_BUNDLE_ID_PREFIX="com.example"
DEFAULT_DEPLOYMENT_TARGET="14.0"
DEFAULT_ORG="Developer"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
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
# Prints debug information when VERBOSE is set.
#
# @param $1 The message to print.
##
debug() {
  if [[ "${VERBOSE:-}" == "true" ]]; then
    echo -e "${CYAN}DEBUG:${NC} $1" >&2
  fi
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
        --xcode                     Generate Xcode project
        --deployment-target <ver>   Minimum macOS version (default: ${DEFAULT_DEPLOYMENT_TARGET})
        --org <organization>        Organization name (default: ${DEFAULT_ORG})
        --app-icon <path>           App icon (.icns, .png, or .icon format)

    create scene <SceneName>        Create a new scene with window
        --with-menus                Include menu commands file
        --with-viewmodel            Include a view model (default: true)
        --no-viewmodel              Exclude view model

    create component <Name>         Create a reusable UI component
        --in <Subfolder>            Place in Components/<Subfolder>/

    create service <ServiceName>    Create a new service class

    create feature <FeatureName>    Create a complete feature module
        --with-viewmodel            Include view model (default: yes)
        --minimal                   Skip view model

    list                            List current project structure

    help                            Show this help message

TEMPLATE LOCATIONS (searched in order):
    1. .project-create/templates/       Project-local overrides
    2. ~/.config/project-create/templates/  User overrides
    3. <script>/templates/              Bundled defaults

EXAMPLES:
    ${SCRIPT_NAME} init MyApp --xcode --bundle-id com.mycompany.myapp
    ${SCRIPT_NAME} create scene Inspector --with-menus
    ${SCRIPT_NAME} create component GradientButton --in Buttons
    ${SCRIPT_NAME} create service CloudSync
    ${SCRIPT_NAME} create feature DocumentEditor

EOF
  exit 0
}

##
# Ensures we're in a valid project directory.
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
# Converts a name to a suitable identifier (PascalCase, alphanumeric only).
#
# @param $1 The name to convert.
##
to_identifier() {
  echo "$1" | sed 's/[^a-zA-Z0-9]//g'
}

##
# Converts a name to lowercase.
#
# @param $1 The name to convert.
##
to_lower() {
  echo "$1" | tr '[:upper:]' '[:lower:]'
}

##
# Generates a UUID in the format used by Xcode (24 hex characters).
##
generate_uuid() {
  # Use openssl if available (more reliable), otherwise fall back to /dev/urandom
  if command -v openssl &> /dev/null; then
    openssl rand -hex 12 | tr 'a-f' 'A-F'
  else
    # Read exactly 12 bytes and convert to hex (24 chars)
    # This avoids SIGPIPE issues from cat|tr|head pattern
    LC_ALL=C tr -dc 'A-F0-9' < /dev/urandom | dd bs=24 count=1 2>/dev/null
  fi
}

# -----------------------------------------------------------------------------
# Template Engine
# -----------------------------------------------------------------------------

##
# Finds a template file by searching template directories in priority order.
#
# @param $1 Relative path to template (e.g., "scene/Scene.swift")
# @return Path to the template file, or empty if not found.
##
find_template() {
  local template_path="$1"
  
  # Search in priority order
  for base in "$LOCAL_TEMPLATES" "$USER_TEMPLATES" "$BUNDLED_TEMPLATES"; do
    local full_path="${base}/${template_path}"
    if [[ -f "$full_path" ]]; then
      debug "Found template: $full_path"
      echo "$full_path"
      return 0
    fi
  done
  
  debug "Template not found: $template_path"
  return 1
}

##
# Processes a template file, replacing placeholders and handling conditionals.
#
# Supported placeholders:
#   {{VAR_NAME}}              - Simple replacement
#   {{#CONDITION}}...{{/CONDITION}} - Conditional block (included if var is "true")
#
# @param $1 Path to template file.
# @param $@ Variable assignments in the form VAR=value.
##
process_template() {
  local template_file="$1"
  shift
  
  if [[ ! -f "$template_file" ]]; then
    error "Template file not found: $template_file"
  fi
  
  # Build associative array of variables
  declare -A vars
  for arg in "$@"; do
    local key="${arg%%=*}"
    local value="${arg#*=}"
    vars["$key"]="$value"
  done
  
  # Read template content
  local content
  content=$(<"$template_file")
  
  # Process conditional blocks first: {{#CONDITION}}...{{/CONDITION}}
  # This handles both inclusion (when true) and removal (when false/missing)
  for key in "${!vars[@]}"; do
    local value="${vars[$key]}"
    if [[ "$value" == "true" ]]; then
      # Include the content, remove the markers
      content=$(echo "$content" | sed "s/{{#${key}}}//g; s/{{\\/${key}}}//g")
    else
      # Remove the entire block including content
      # Use perl for multi-line matching
      content=$(echo "$content" | perl -0777 -pe "s/\{\{#${key}\}\}.*?\{\{\/${key}\}\}\n?//gs")
    fi
  done
  
  # Remove any remaining conditional blocks (for undefined variables)
  content=$(echo "$content" | perl -0777 -pe 's/\{\{#\w+\}\}.*?\{\{\/\w+\}\}\n?//gs')
  
  # Process simple replacements: {{VAR_NAME}}
  for key in "${!vars[@]}"; do
    local value="${vars[$key]}"
    # Escape special characters in value for sed
    local escaped_value
    escaped_value=$(printf '%s\n' "$value" | sed 's/[&/\]/\\&/g')
    content=$(echo "$content" | sed "s/{{${key}}}/${escaped_value}/g")
  done
  
  echo "$content"
}

##
# Creates a file from a template with variable substitution.
#
# @param $1 Template path (relative to templates directory).
# @param $2 Output file path.
# @param $@ Variable assignments (VAR=value).
##
create_from_template() {
  local template_rel="$1"
  local output_path="$2"
  shift 2
  
  local template_file
  template_file=$(find_template "$template_rel") || error "Template not found: $template_rel"
  
  if [[ -f "$output_path" ]]; then
    warn "File already exists, skipping: $output_path"
    return 1
  fi
  
  local content
  content=$(process_template "$template_file" "$@")
  
  # Ensure parent directory exists
  mkdir -p "$(dirname "$output_path")"
  
  echo "$content" > "$output_path"
  success "Created: $output_path"
  return 0
}

##
# Copies a template file directly (for files without placeholders).
#
# @param $1 Template path (relative to templates directory).
# @param $2 Output file path.
##
copy_template() {
  local template_rel="$1"
  local output_path="$2"
  
  local template_file
  template_file=$(find_template "$template_rel") || error "Template not found: $template_rel"
  
  if [[ -f "$output_path" ]]; then
    warn "File already exists, skipping: $output_path"
    return 1
  fi
  
  mkdir -p "$(dirname "$output_path")"
  cp "$template_file" "$output_path"
  success "Created: $output_path"
  return 0
}

# -----------------------------------------------------------------------------
# Command: init
# -----------------------------------------------------------------------------

##
# Initializes a new project structure.
#
# @param $@ Command arguments.
##
cmd_init() {
  local name=""
  local bundle_id=""
  local output_dir=""
  local with_xcode="false"
  local deployment_target="$DEFAULT_DEPLOYMENT_TARGET"
  local org="$DEFAULT_ORG"
  local app_icon=""
  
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
      --xcode)
        with_xcode="true"
        shift
        ;;
      --deployment-target)
        deployment_target="$2"
        shift 2
        ;;
      --org)
        org="$2"
        shift 2
        ;;
      --app-icon)
        app_icon="$2"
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
  
  # If name contains a path, extract it as output_dir and use basename as name
  if [[ "$name" == *"/"* ]]; then
    # User provided a path like ../IconStudio or /path/to/MyApp
    output_dir="${output_dir:-$name}"
    name=$(basename "$name")
  fi
  
  name=$(to_identifier "$name")
  bundle_id="${bundle_id:-${DEFAULT_BUNDLE_ID_PREFIX}.$(to_lower "$name")}"
  output_dir="${output_dir:-./${name}}"
  
  # Resolve output_dir to absolute path for clarity
  # This ensures we create in the right place regardless of where we cd later
  if [[ "$output_dir" != /* ]]; then
    output_dir="$(pwd)/${output_dir}"
  fi
  # Normalize the path (remove .. and .)
  output_dir="$(cd "$(dirname "$output_dir")" 2>/dev/null && pwd)/$(basename "$output_dir")" || output_dir="$output_dir"
  
  info "Creating project: ${name}"
  info "Bundle ID: ${bundle_id}"
  info "Output: ${output_dir}"
  echo
  
  # Resolve app_icon path before changing directories
  if [[ -n "$app_icon" ]]; then
    if [[ "$app_icon" != /* ]]; then
      app_icon="$(pwd)/${app_icon}"
    fi
    # Normalize and verify existence
    if [[ -e "$app_icon" ]]; then
      app_icon="$(cd "$(dirname "$app_icon")" && pwd)/$(basename "$app_icon")"
    else
      error "App icon not found: $app_icon"
    fi
    info "App icon: ${app_icon}"
  fi
  
  # Create directory structure
  ensure_dir "${output_dir}"
  cd "${output_dir}"
  
  # Common template variables
  local year
  year=$(date +%Y)
  
  # App directory
  ensure_dir "App"
  create_from_template "app/App.swift" "App/${name}App.swift" \
    "PROJECT_NAME=${name}"
  create_from_template "app/AppDelegate.swift" "App/AppDelegate.swift" \
    "PROJECT_NAME=${name}"
  create_from_template "app/AppState.swift" "App/AppState.swift" \
    "PROJECT_NAME=${name}"
  copy_template "app/WindowIdentifier.swift" "App/WindowIdentifier.swift"
  
  # Main scene
  ensure_dir "Scenes/Main/ViewModels"
  create_from_template "app/main/MainScene.swift" "Scenes/Main/MainScene.swift" \
    "PROJECT_NAME=${name}"
  create_from_template "app/main/MainContentView.swift" "Scenes/Main/MainContentView.swift" \
    "PROJECT_NAME=${name}"
  copy_template "app/main/MainMenuCommands.swift" "Scenes/Main/MainMenuCommands.swift"
  copy_template "app/main/MainViewModel.swift" "Scenes/Main/ViewModels/MainViewModel.swift"
  copy_template "app/main/MainFocusedValue.swift" "Scenes/Main/ViewModels/MainFocusedValue.swift"
  
  # Feature directories
  ensure_dir "Features"
  touch "Features/.gitkeep"
  
  # Component directories
  ensure_dir "Components/Buttons"
  ensure_dir "Components/Panels"
  ensure_dir "Components/Controls"
  ensure_dir "Components/Modifiers"
  touch "Components/.gitkeep"
  
  # Services
  ensure_dir "Services"
  touch "Services/.gitkeep"
  
  # Models
  ensure_dir "Models"
  touch "Models/.gitkeep"
  
  # Utilities
  ensure_dir "Utilities/Extensions"
  ensure_dir "Utilities/Helpers"
  touch "Utilities/.gitkeep"
  
  # Resources
  ensure_dir "Resources"
  create_from_template "xcode/Info.plist" "Resources/Info.plist" \
    "YEAR=${year}"
  copy_template "xcode/Entitlements.plist" "Resources/${name}.entitlements"
  
  # App icon (if provided)
  if [[ -n "$app_icon" ]]; then
    setup_app_icon "$app_icon" "$name"
  fi
  
  # Xcode project
  if [[ "$with_xcode" == "true" ]]; then
    generate_xcode_project "$name" "$bundle_id" "$deployment_target" "$org"
  fi
  
  echo
  success "Project ${name} created successfully!"
  echo
  info "Next steps:"
  if [[ "$with_xcode" == "true" ]]; then
    echo "  1. open ${name}.xcodeproj"
  else
    echo "  1. cd ${output_dir}"
    echo "  2. Create an Xcode project or run: ${SCRIPT_NAME} xcode"
  fi
  echo "  3. Use '${SCRIPT_NAME} create' to add scenes, components, etc."
}

# -----------------------------------------------------------------------------
# Command: create scene
# -----------------------------------------------------------------------------

##
# Creates a new scene with associated files.
#
# @param $@ Command arguments.
##
cmd_create_scene() {
  local name=""
  local with_menus="false"
  local with_viewmodel="true"
  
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
  local name_lower=$(to_lower "$name")
  local scene_dir="Scenes/${name}"
  
  info "Creating scene: ${name}"
  echo
  
  # Create scene directory
  ensure_dir "${scene_dir}"
  
  # Template variables
  local vars=(
    "NAME=${name}"
    "NAME_LOWER=${name_lower}"
    "WITH_MENUS=${with_menus}"
    "WITH_VIEWMODEL=${with_viewmodel}"
  )
  
  # Create scene files
  create_from_template "scene/Scene.swift" "${scene_dir}/${name}Scene.swift" "${vars[@]}"
  create_from_template "scene/ContentView.swift" "${scene_dir}/${name}ContentView.swift" "${vars[@]}"
  
  if [[ "$with_menus" == "true" ]]; then
    create_from_template "scene/MenuCommands.swift" "${scene_dir}/${name}MenuCommands.swift" "${vars[@]}"
  fi
  
  if [[ "$with_viewmodel" == "true" ]]; then
    ensure_dir "${scene_dir}/ViewModels"
    create_from_template "scene/ViewModel.swift" "${scene_dir}/ViewModels/${name}ViewModel.swift" "${vars[@]}"
    create_from_template "scene/FocusedValue.swift" "${scene_dir}/ViewModels/${name}FocusedValue.swift" "${vars[@]}"
  fi
  
  # Update WindowIdentifier.swift
  update_window_identifier "$name" "$name_lower"
  
  echo
  success "Scene ${name} created successfully!"
  echo
  info "Don't forget to:"
  echo "  1. Add ${name}Scene(appState: appState) to your App's body"
  echo "  2. Import any required dependencies"
}

##
# Updates WindowIdentifier.swift with a new scene identifier.
#
# @param $1 Scene name (PascalCase).
# @param $2 Scene name (lowercase).
##
update_window_identifier() {
  local name="$1"
  local name_lower="$2"
  local window_id_file="App/WindowIdentifier.swift"
  
  if [[ -f "$window_id_file" ]]; then
    if ! grep -q "static let ${name_lower}" "$window_id_file"; then
      # Add new identifier before the closing brace
      local tmp_file
      tmp_file=$(mktemp)
      
      # Use awk for reliable multi-line insertion
      awk -v name="$name" -v name_lower="$name_lower" '
        /^}$/ {
          print ""
          print "  /// The " name " window."
          print "  static let " name_lower " = \"" name_lower "\""
        }
        { print }
      ' "$window_id_file" > "$tmp_file" && mv "$tmp_file" "$window_id_file"
      
      success "Updated WindowIdentifier.swift with '${name_lower}'"
    fi
  fi
}

# -----------------------------------------------------------------------------
# Command: create component
# -----------------------------------------------------------------------------

##
# Creates a new reusable component.
#
# @param $@ Command arguments.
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
  create_from_template "component/Component.swift" "${component_dir}/${name}.swift" \
    "NAME=${name}"
  
  echo
  success "Component ${name} created successfully!"
}

# -----------------------------------------------------------------------------
# Command: create service
# -----------------------------------------------------------------------------

##
# Creates a new service class.
#
# @param $@ Command arguments.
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
  local name_lower=$(to_lower "$name")
  
  info "Creating service: ${name}Service"
  echo
  
  ensure_dir "Services"
  create_from_template "service/Service.swift" "Services/${name}Service.swift" \
    "NAME=${name}" \
    "NAME_LOWER=${name_lower}"
  
  echo
  success "Service ${name}Service created successfully!"
}

# -----------------------------------------------------------------------------
# Command: create feature
# -----------------------------------------------------------------------------

##
# Creates a complete feature module.
#
# @param $@ Command arguments.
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
  
  # Template variables
  local vars=(
    "NAME=${name}"
    "WITH_VIEWMODEL=${with_viewmodel}"
  )
  
  ensure_dir "${feature_dir}/Views"
  ensure_dir "${feature_dir}/Models"
  
  create_from_template "feature/View.swift" "${feature_dir}/Views/${name}View.swift" "${vars[@]}"
  create_from_template "feature/Model.swift" "${feature_dir}/Models/${name}Model.swift" "${vars[@]}"
  
  if [[ "$with_viewmodel" == "true" ]]; then
    ensure_dir "${feature_dir}/ViewModels"
    create_from_template "feature/ViewModel.swift" "${feature_dir}/ViewModels/${name}ViewModel.swift" "${vars[@]}"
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
    create scene <Name>               Basic scene with content view
    create scene <Name> --with-menus  Include menu commands
    create scene <Name> --no-viewmodel  Exclude view model

  Components:
    create component <Name>           Basic reusable component
    create component <Name> --in <Dir>  Place in subfolder

  Services:
    create service <Name>             Service class with shared instance

  Features:
    create feature <Name>             Complete feature module
    create feature <Name> --minimal   Without view model

Template search paths:
EOF

  for path in "$LOCAL_TEMPLATES" "$USER_TEMPLATES" "$BUNDLED_TEMPLATES"; do
    if [[ -d "$path" ]]; then
      echo -e "  ${GREEN}✓${NC} $path"
    else
      echo -e "  ${YELLOW}-${NC} $path (not found)"
    fi
  done

  if [[ -d "Scenes" ]]; then
    echo
    echo "Current project structure:"
    echo
    echo "Scenes:"
    for dir in Scenes/*/; do
      if [[ -d "$dir" ]]; then
        echo "  - $(basename "$dir")"
      fi
    done
    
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
  fi
}

# -----------------------------------------------------------------------------
# App Icon Processing
# -----------------------------------------------------------------------------

##
# Sets up an app icon from a source file.
# Detects format and delegates to appropriate handler.
#
# @param $1 Source icon path (.icns, .png, or .icon)
# @param $2 Project name
##
setup_app_icon() {
  local source="$1"
  local name="$2"
  
  if [[ ! -e "$source" ]]; then
    error "App icon not found: $source"
  fi
  
  local ext="${source##*.}"
  ext=$(echo "$ext" | tr '[:upper:]' '[:lower:]')
  
  case "$ext" in
    icns)
      setup_app_icon_icns "$source" "$name"
      ;;
    png)
      setup_app_icon_png "$source" "$name"
      ;;
    icon)
      setup_app_icon_unified "$source" "$name"
      ;;
    *)
      error "Unsupported icon format: .$ext (supported: .icns, .png, .icon)"
      ;;
  esac
}

##
# Sets up an app icon from an .icns file.
# Copies the file and updates Info.plist.
#
# @param $1 Source .icns path
# @param $2 Project name
##
setup_app_icon_icns() {
  local source="$1"
  local name="$2"
  local dest="Resources/AppIcon.icns"
  
  cp "$source" "$dest"
  success "Copied app icon: $dest"
  
  # Update Info.plist to reference the .icns file
  if [[ -f "Resources/Info.plist" ]]; then
    # Add CFBundleIconFile entry
    local tmp_file
    tmp_file=$(mktemp)
    
    # Insert CFBundleIconFile before the closing </dict>
    awk '
      /<\/dict>/ && !inserted {
        print "  <key>CFBundleIconFile</key>"
        print "  <string>AppIcon</string>"
        inserted = 1
      }
      { print }
    ' "Resources/Info.plist" > "$tmp_file" && mv "$tmp_file" "Resources/Info.plist"
    
    success "Updated Info.plist with icon reference"
  fi
}

##
# Sets up an app icon from a .png file.
# Creates an Asset Catalog with properly sized variants.
#
# @param $1 Source .png path
# @param $2 Project name
##
setup_app_icon_png() {
  local source="$1"
  local name="$2"
  local assets_dir="Resources/Assets.xcassets"
  local iconset_dir="${assets_dir}/AppIcon.appiconset"
  
  # Create asset catalog structure
  ensure_dir "$assets_dir"
  ensure_dir "$iconset_dir"
  
  # Create root Contents.json for asset catalog
  cat > "${assets_dir}/Contents.json" << 'EOF'
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
EOF
  
  # Check if sips is available (macOS built-in)
  if command -v sips &> /dev/null; then
    # Generate all required icon sizes for macOS
    # Sizes: 16, 32, 128, 256, 512 at 1x and 2x
    local sizes=(16 32 128 256 512)
    
    info "Generating icon sizes from PNG..."
    
    for size in "${sizes[@]}"; do
      # 1x version
      sips -z "$size" "$size" "$source" --out "${iconset_dir}/icon_${size}x${size}.png" &>/dev/null
      
      # 2x version (double the size)
      local size2x=$((size * 2))
      sips -z "$size2x" "$size2x" "$source" --out "${iconset_dir}/icon_${size}x${size}@2x.png" &>/dev/null
    done
    
    success "Generated icon sizes: 16, 32, 128, 256, 512 (@1x and @2x)"
  else
    # Fallback: just copy the source PNG and let Xcode handle resizing
    warn "sips not found (not on macOS?) - copying source PNG as-is"
    cp "$source" "${iconset_dir}/icon_512x512@2x.png"
  fi
  
  # Create Contents.json for the appiconset
  cat > "${iconset_dir}/Contents.json" << 'EOF'
{
  "images" : [
    {
      "filename" : "icon_16x16.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "16x16"
    },
    {
      "filename" : "icon_16x16@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "16x16"
    },
    {
      "filename" : "icon_32x32.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "32x32"
    },
    {
      "filename" : "icon_32x32@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "32x32"
    },
    {
      "filename" : "icon_128x128.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "128x128"
    },
    {
      "filename" : "icon_128x128@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "128x128"
    },
    {
      "filename" : "icon_256x256.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "256x256"
    },
    {
      "filename" : "icon_256x256@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "256x256"
    },
    {
      "filename" : "icon_512x512.png",
      "idiom" : "mac",
      "scale" : "1x",
      "size" : "512x512"
    },
    {
      "filename" : "icon_512x512@2x.png",
      "idiom" : "mac",
      "scale" : "2x",
      "size" : "512x512"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
EOF
  
  success "Created Asset Catalog: ${assets_dir}"
}

##
# Sets up an app icon from Apple's unified .icon format.
# This format is supported in Xcode 15+ / macOS Sonoma+.
#
# @param $1 Source .icon path (actually a directory)
# @param $2 Project name
##
setup_app_icon_unified() {
  local source="$1"
  local name="$2"
  local assets_dir="Resources/Assets.xcassets"
  
  # Create asset catalog structure
  ensure_dir "$assets_dir"
  
  # Create root Contents.json for asset catalog
  cat > "${assets_dir}/Contents.json" << 'EOF'
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
EOF
  
  # .icon files are actually directories - copy the whole thing
  if [[ -d "$source" ]]; then
    cp -R "$source" "${assets_dir}/AppIcon.solidimagestack"
    success "Copied unified icon: ${assets_dir}/AppIcon.solidimagestack"
  else
    # It might be a file that needs to be treated differently
    # Try copying as-is
    ensure_dir "${assets_dir}/AppIcon.solidimagestack"
    cp "$source" "${assets_dir}/AppIcon.solidimagestack/"
    
    # Create a basic Contents.json if needed
    if [[ ! -f "${assets_dir}/AppIcon.solidimagestack/Contents.json" ]]; then
      cat > "${assets_dir}/AppIcon.solidimagestack/Contents.json" << 'EOF'
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "layers" : [
    {
      "filename" : "Front.solidimagestacklayer"
    },
    {
      "filename" : "Back.solidimagestacklayer"
    }
  ]
}
EOF
    fi
    success "Created unified icon structure: ${assets_dir}/AppIcon.solidimagestack"
  fi
}

##
# Checks if an Asset Catalog exists in the project.
##
has_asset_catalog() {
  [[ -d "Resources/Assets.xcassets" ]]
}

# -----------------------------------------------------------------------------
# Xcode Project Generation
# -----------------------------------------------------------------------------

##
# Generates an Xcode project for the current structure.
#
# @param $1 Project name.
# @param $2 Bundle identifier.
# @param $3 Deployment target.
# @param $4 Organization name.
##
generate_xcode_project() {
  local name="$1"
  local bundle_id="$2"
  local deployment_target="$3"
  local org="$4"
  
  local proj_dir="${name}.xcodeproj"
  
  info "Generating Xcode project: ${proj_dir}"
  
  ensure_dir "${proj_dir}"
  
  # Collect all Swift files
  local -a swift_files=()
  while IFS= read -r -d '' file; do
    swift_files+=("${file#./}")
  done < <(find . -name "*.swift" -type f -print0 | sort -z)
  
  # Collect resource files (asset catalogs, icns, plists in Resources)
  local -a resource_files=()
  local has_xcassets="false"
  local has_icns="false"
  
  if [[ -d "Resources/Assets.xcassets" ]]; then
    resource_files+=("Resources/Assets.xcassets")
    has_xcassets="true"
  fi
  
  if [[ -f "Resources/AppIcon.icns" ]]; then
    resource_files+=("Resources/AppIcon.icns")
    has_icns="true"
  fi
  
  # Generate UUIDs
  local ROOT_GROUP=$(generate_uuid)
  local MAIN_GROUP=$(generate_uuid)
  local PRODUCTS_GROUP=$(generate_uuid)
  local APP_TARGET=$(generate_uuid)
  local PROJECT=$(generate_uuid)
  local APP_PRODUCT=$(generate_uuid)
  local CONFIG_LIST_PROJECT=$(generate_uuid)
  local CONFIG_LIST_TARGET=$(generate_uuid)
  local DEBUG_PROJECT=$(generate_uuid)
  local RELEASE_PROJECT=$(generate_uuid)
  local DEBUG_TARGET=$(generate_uuid)
  local RELEASE_TARGET=$(generate_uuid)
  local SOURCES_PHASE=$(generate_uuid)
  local FRAMEWORKS_PHASE=$(generate_uuid)
  local RESOURCES_PHASE=$(generate_uuid)
  
  # Generate file references and build files
  declare -A file_refs
  declare -A build_refs
  declare -A group_refs
  declare -A resource_refs
  declare -A resource_build_refs
  
  for file in "${swift_files[@]}"; do
    file_refs["$file"]=$(generate_uuid)
    build_refs["$file"]=$(generate_uuid)
  done
  
  for res in "${resource_files[@]}"; do
    resource_refs["$res"]=$(generate_uuid)
    resource_build_refs["$res"]=$(generate_uuid)
  done
  
  # Pre-generate group UUIDs for known directories
  for grp in "App" "Scenes" "Features" "Components" "Services" "Models" "Utilities" "Resources"; do
    if [[ -d "$grp" ]]; then
      group_refs["$grp"]=$(generate_uuid)
    fi
  done
  
  # Find all subdirectories and generate UUIDs
  # Exclude .xcassets and its contents since Xcode treats them as opaque bundles
  while IFS= read -r -d '' dir; do
    local rel_dir="${dir#./}"
    # Skip empty, current dir, already tracked, or asset catalog internals
    if [[ -n "$rel_dir" ]] && [[ "$rel_dir" != "." ]] && [[ -z "${group_refs[$rel_dir]:-}" ]]; then
      # Skip .xcassets directories and anything inside them
      if [[ "$rel_dir" != *.xcassets ]] && [[ "$rel_dir" != */*.xcassets/* ]] && [[ "$rel_dir" != *.xcassets/* ]]; then
        group_refs["$rel_dir"]=$(generate_uuid)
      fi
    fi
  done < <(find . -mindepth 1 -type d -not -path "./${proj_dir}*" -not -path "./.git*" -print0 | sort -z)
  
  # Build the pbxproj file
  local pbxproj="${proj_dir}/project.pbxproj"
  
  cat > "$pbxproj" << PBXHEADER
// !&#36;*UTF8*&#36;!
{
  archiveVersion = 1;
  classes = {
  };
  objectVersion = 56;
  objects = {

/* Begin PBXBuildFile section */
PBXHEADER

  # Build file entries for Swift files
  for file in "${swift_files[@]}"; do
    local filename=$(basename "$file")
    echo "    ${build_refs[$file]} /* ${filename} in Sources */ = {isa = PBXBuildFile; fileRef = ${file_refs[$file]} /* ${filename} */; };" >> "$pbxproj"
  done
  
  # Build file entries for resources
  for res in "${resource_files[@]}"; do
    local resname=$(basename "$res")
    echo "    ${resource_build_refs[$res]} /* ${resname} in Resources */ = {isa = PBXBuildFile; fileRef = ${resource_refs[$res]} /* ${resname} */; };" >> "$pbxproj"
  done

  cat >> "$pbxproj" << PBXFILES
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
    ${APP_PRODUCT} /* ${name}.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = "${name}.app"; sourceTree = BUILT_PRODUCTS_DIR; };
PBXFILES

  # File references for Swift files
  for file in "${swift_files[@]}"; do
    local filename=$(basename "$file")
    echo "    ${file_refs[$file]} /* ${filename} */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"${filename}\"; sourceTree = \"<group>\"; };" >> "$pbxproj"
  done
  
  # File references for resources
  for res in "${resource_files[@]}"; do
    local resname=$(basename "$res")
    local restype=""
    case "$resname" in
      *.xcassets)
        restype="folder.assetcatalog"
        ;;
      *.icns)
        restype="image.icns"
        ;;
      *)
        restype="file"
        ;;
    esac
    echo "    ${resource_refs[$res]} /* ${resname} */ = {isa = PBXFileReference; lastKnownFileType = ${restype}; path = \"${resname}\"; sourceTree = \"<group>\"; };" >> "$pbxproj"
  done

  cat >> "$pbxproj" << PBXGROUPS
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
    ${FRAMEWORKS_PHASE} /* Frameworks */ = {
      isa = PBXFrameworksBuildPhase;
      buildActionMask = 2147483647;
      files = (
      );
      runOnlyForDeploymentPostprocessing = 0;
    };
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
    ${ROOT_GROUP} = {
      isa = PBXGroup;
      children = (
        ${MAIN_GROUP} /* ${name} */,
        ${PRODUCTS_GROUP} /* Products */,
      );
      sourceTree = "<group>";
    };
    ${MAIN_GROUP} /* ${name} */ = {
      isa = PBXGroup;
      children = (
PBXGROUPS

  # Add top-level groups to main group
  for grp in "App" "Scenes" "Features" "Components" "Services" "Models" "Utilities" "Resources"; do
    if [[ -d "$grp" ]]; then
      echo "        ${group_refs[$grp]} /* ${grp} */," >> "$pbxproj"
    fi
  done

  cat >> "$pbxproj" << PBXMAINEND
      );
      name = "${name}";
      sourceTree = "<group>";
    };
    ${PRODUCTS_GROUP} /* Products */ = {
      isa = PBXGroup;
      children = (
        ${APP_PRODUCT} /* ${name}.app */,
      );
      name = Products;
      sourceTree = "<group>";
    };
PBXMAINEND

  # Generate group entries for each directory
  for grp in "${!group_refs[@]}"; do
    local grp_name=$(basename "$grp")
    local grp_path="$grp"
    
    echo "    ${group_refs[$grp]} /* ${grp_name} */ = {" >> "$pbxproj"
    echo "      isa = PBXGroup;" >> "$pbxproj"
    echo "      children = (" >> "$pbxproj"
    
    # Add files in this directory
    for file in "${swift_files[@]}"; do
      local file_dir=$(dirname "$file")
      if [[ "$file_dir" == "$grp" ]]; then
        local filename=$(basename "$file")
        echo "        ${file_refs[$file]} /* ${filename} */," >> "$pbxproj"
      fi
    done
    
    # Add resource files in this directory
    for res in "${resource_files[@]}"; do
      local res_dir=$(dirname "$res")
      if [[ "$res_dir" == "$grp" ]]; then
        local resname=$(basename "$res")
        echo "        ${resource_refs[$res]} /* ${resname} */," >> "$pbxproj"
      fi
    done
    
    # Add subdirectories
    for subgrp in "${!group_refs[@]}"; do
      local parent=$(dirname "$subgrp")
      if [[ "$parent" == "$grp" ]]; then
        local subname=$(basename "$subgrp")
        echo "        ${group_refs[$subgrp]} /* ${subname} */," >> "$pbxproj"
      fi
    done
    
    echo "      );" >> "$pbxproj"
    
    # Determine path - for nested groups, just use the basename
    local parent_dir=$(dirname "$grp")
    if [[ "$parent_dir" == "." ]]; then
      echo "      path = \"${grp_name}\";" >> "$pbxproj"
    else
      echo "      path = \"${grp_name}\";" >> "$pbxproj"
    fi
    
    echo "      sourceTree = \"<group>\";" >> "$pbxproj"
    echo "    };" >> "$pbxproj"
  done

  cat >> "$pbxproj" << PBXTARGET
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
    ${APP_TARGET} /* ${name} */ = {
      isa = PBXNativeTarget;
      buildConfigurationList = ${CONFIG_LIST_TARGET} /* Build configuration list for PBXNativeTarget "${name}" */;
      buildPhases = (
        ${SOURCES_PHASE} /* Sources */,
        ${FRAMEWORKS_PHASE} /* Frameworks */,
        ${RESOURCES_PHASE} /* Resources */,
      );
      buildRules = (
      );
      dependencies = (
      );
      name = "${name}";
      productName = "${name}";
      productReference = ${APP_PRODUCT} /* ${name}.app */;
      productType = "com.apple.product-type.application";
    };
/* End PBXNativeTarget section */

/* Begin PBXProject section */
    ${PROJECT} /* Project object */ = {
      isa = PBXProject;
      attributes = {
        BuildIndependentTargetsInParallel = 1;
        LastSwiftUpdateCheck = 1500;
        LastUpgradeCheck = 1500;
        ORGANIZATIONNAME = "${org}";
        TargetAttributes = {
          ${APP_TARGET} = {
            CreatedOnToolsVersion = 15.0;
          };
        };
      };
      buildConfigurationList = ${CONFIG_LIST_PROJECT} /* Build configuration list for PBXProject "${name}" */;
      compatibilityVersion = "Xcode 14.0";
      developmentRegion = en;
      hasScannedForEncodings = 0;
      knownRegions = (
        en,
        Base,
      );
      mainGroup = ${ROOT_GROUP};
      productRefGroup = ${PRODUCTS_GROUP} /* Products */;
      projectDirPath = "";
      projectRoot = "";
      targets = (
        ${APP_TARGET} /* ${name} */,
      );
    };
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
    ${RESOURCES_PHASE} /* Resources */ = {
      isa = PBXResourcesBuildPhase;
      buildActionMask = 2147483647;
      files = (
PBXTARGET

  # Add resource files to the build phase
  for res in "${resource_files[@]}"; do
    local resname=$(basename "$res")
    echo "        ${resource_build_refs[$res]} /* ${resname} in Resources */," >> "$pbxproj"
  done
  
  cat >> "$pbxproj" << PBXRESOURCES
      );
      runOnlyForDeploymentPostprocessing = 0;
    };
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
    ${SOURCES_PHASE} /* Sources */ = {
      isa = PBXSourcesBuildPhase;
      buildActionMask = 2147483647;
      files = (
PBXRESOURCES

  # Add source files to build phase
  for file in "${swift_files[@]}"; do
    local filename=$(basename "$file")
    echo "        ${build_refs[$file]} /* ${filename} in Sources */," >> "$pbxproj"
  done

  cat >> "$pbxproj" << PBXCONFIGS
      );
      runOnlyForDeploymentPostprocessing = 0;
    };
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
    ${DEBUG_PROJECT} /* Debug */ = {
      isa = XCBuildConfiguration;
      buildSettings = {
        ALWAYS_SEARCH_USER_PATHS = NO;
        CLANG_ANALYZER_NONNULL = YES;
        CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
        CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
        CLANG_ENABLE_MODULES = YES;
        CLANG_ENABLE_OBJC_ARC = YES;
        CLANG_ENABLE_OBJC_WEAK = YES;
        CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
        CLANG_WARN_BOOL_CONVERSION = YES;
        CLANG_WARN_COMMA = YES;
        CLANG_WARN_CONSTANT_CONVERSION = YES;
        CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
        CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
        CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
        CLANG_WARN_EMPTY_BODY = YES;
        CLANG_WARN_ENUM_CONVERSION = YES;
        CLANG_WARN_INFINITE_RECURSION = YES;
        CLANG_WARN_INT_CONVERSION = YES;
        CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
        CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
        CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
        CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
        CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
        CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
        CLANG_WARN_STRICT_PROTOTYPES = YES;
        CLANG_WARN_SUSPICIOUS_MOVE = YES;
        CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
        CLANG_WARN_UNREACHABLE_CODE = YES;
        CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
        COPY_PHASE_STRIP = NO;
        DEBUG_INFORMATION_FORMAT = dwarf;
        ENABLE_STRICT_OBJC_MSGSEND = YES;
        ENABLE_TESTABILITY = YES;
        GCC_C_LANGUAGE_STANDARD = gnu11;
        GCC_DYNAMIC_NO_PIC = NO;
        GCC_NO_COMMON_BLOCKS = YES;
        GCC_OPTIMIZATION_LEVEL = 0;
        GCC_PREPROCESSOR_DEFINITIONS = (
          "DEBUG=1",
          "\$(inherited)",
        );
        GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
        GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
        GCC_WARN_UNDECLARED_SELECTOR = YES;
        GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
        GCC_WARN_UNUSED_FUNCTION = YES;
        GCC_WARN_UNUSED_VARIABLE = YES;
        MACOSX_DEPLOYMENT_TARGET = ${deployment_target};
        MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
        MTL_FAST_MATH = YES;
        ONLY_ACTIVE_ARCH = YES;
        SDKROOT = macosx;
        SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
        SWIFT_OPTIMIZATION_LEVEL = "-Onone";
        SWIFT_VERSION = 5.0;
      };
      name = Debug;
    };
    ${RELEASE_PROJECT} /* Release */ = {
      isa = XCBuildConfiguration;
      buildSettings = {
        ALWAYS_SEARCH_USER_PATHS = NO;
        CLANG_ANALYZER_NONNULL = YES;
        CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
        CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
        CLANG_ENABLE_MODULES = YES;
        CLANG_ENABLE_OBJC_ARC = YES;
        CLANG_ENABLE_OBJC_WEAK = YES;
        CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
        CLANG_WARN_BOOL_CONVERSION = YES;
        CLANG_WARN_COMMA = YES;
        CLANG_WARN_CONSTANT_CONVERSION = YES;
        CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
        CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
        CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
        CLANG_WARN_EMPTY_BODY = YES;
        CLANG_WARN_ENUM_CONVERSION = YES;
        CLANG_WARN_INFINITE_RECURSION = YES;
        CLANG_WARN_INT_CONVERSION = YES;
        CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
        CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
        CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
        CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
        CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
        CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
        CLANG_WARN_STRICT_PROTOTYPES = YES;
        CLANG_WARN_SUSPICIOUS_MOVE = YES;
        CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
        CLANG_WARN_UNREACHABLE_CODE = YES;
        CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
        COPY_PHASE_STRIP = NO;
        DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
        ENABLE_NS_ASSERTIONS = NO;
        ENABLE_STRICT_OBJC_MSGSEND = YES;
        GCC_C_LANGUAGE_STANDARD = gnu11;
        GCC_NO_COMMON_BLOCKS = YES;
        GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
        GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
        GCC_WARN_UNDECLARED_SELECTOR = YES;
        GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
        GCC_WARN_UNUSED_FUNCTION = YES;
        GCC_WARN_UNUSED_VARIABLE = YES;
        MACOSX_DEPLOYMENT_TARGET = ${deployment_target};
        MTL_ENABLE_DEBUG_INFO = NO;
        MTL_FAST_MATH = YES;
        SDKROOT = macosx;
        SWIFT_COMPILATION_MODE = wholemodule;
        SWIFT_OPTIMIZATION_LEVEL = "-O";
        SWIFT_VERSION = 5.0;
      };
      name = Release;
    };
    ${DEBUG_TARGET} /* Debug */ = {
      isa = XCBuildConfiguration;
      buildSettings = {
        ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
        ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
        CODE_SIGN_ENTITLEMENTS = "Resources/${name}.entitlements";
        CODE_SIGN_STYLE = Automatic;
        COMBINE_HIDPI_IMAGES = YES;
        CURRENT_PROJECT_VERSION = 1;
        ENABLE_PREVIEWS = YES;
        GENERATE_INFOPLIST_FILE = NO;
        INFOPLIST_FILE = "Resources/Info.plist";
        INFOPLIST_KEY_NSHumanReadableCopyright = "";
        INFOPLIST_KEY_NSMainNibFile = "";
        INFOPLIST_KEY_NSPrincipalClass = NSApplication;
        LD_RUNPATH_SEARCH_PATHS = (
          "\$(inherited)",
          "@executable_path/../Frameworks",
        );
        MARKETING_VERSION = 1.0;
        PRODUCT_BUNDLE_IDENTIFIER = "${bundle_id}";
        PRODUCT_NAME = "\$(TARGET_NAME)";
        SWIFT_EMIT_LOC_STRINGS = YES;
        SWIFT_VERSION = 5.0;
      };
      name = Debug;
    };
    ${RELEASE_TARGET} /* Release */ = {
      isa = XCBuildConfiguration;
      buildSettings = {
        ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
        ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
        CODE_SIGN_ENTITLEMENTS = "Resources/${name}.entitlements";
        CODE_SIGN_STYLE = Automatic;
        COMBINE_HIDPI_IMAGES = YES;
        CURRENT_PROJECT_VERSION = 1;
        ENABLE_PREVIEWS = YES;
        GENERATE_INFOPLIST_FILE = NO;
        INFOPLIST_FILE = "Resources/Info.plist";
        INFOPLIST_KEY_NSHumanReadableCopyright = "";
        INFOPLIST_KEY_NSMainNibFile = "";
        INFOPLIST_KEY_NSPrincipalClass = NSApplication;
        LD_RUNPATH_SEARCH_PATHS = (
          "\$(inherited)",
          "@executable_path/../Frameworks",
        );
        MARKETING_VERSION = 1.0;
        PRODUCT_BUNDLE_IDENTIFIER = "${bundle_id}";
        PRODUCT_NAME = "\$(TARGET_NAME)";
        SWIFT_EMIT_LOC_STRINGS = YES;
        SWIFT_VERSION = 5.0;
      };
      name = Release;
    };
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
    ${CONFIG_LIST_PROJECT} /* Build configuration list for PBXProject "${name}" */ = {
      isa = XCConfigurationList;
      buildConfigurations = (
        ${DEBUG_PROJECT} /* Debug */,
        ${RELEASE_PROJECT} /* Release */,
      );
      defaultConfigurationIsVisible = 0;
      defaultConfigurationName = Release;
    };
    ${CONFIG_LIST_TARGET} /* Build configuration list for PBXNativeTarget "${name}" */ = {
      isa = XCConfigurationList;
      buildConfigurations = (
        ${DEBUG_TARGET} /* Debug */,
        ${RELEASE_TARGET} /* Release */,
      );
      defaultConfigurationIsVisible = 0;
      defaultConfigurationName = Release;
    };
/* End XCConfigurationList section */
  };
  rootObject = ${PROJECT} /* Project object */;
}
PBXCONFIGS

  success "Generated: ${pbxproj}"
}

# -----------------------------------------------------------------------------
# Command: xcode
# -----------------------------------------------------------------------------

##
# Generates an Xcode project in an existing project structure.
#
# @param $@ Command arguments.
##
cmd_xcode() {
  local deployment_target="$DEFAULT_DEPLOYMENT_TARGET"
  local org="$DEFAULT_ORG"
  
  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --deployment-target)
        deployment_target="$2"
        shift 2
        ;;
      --org)
        org="$2"
        shift 2
        ;;
      -*)
        error "Unknown option: $1"
        ;;
      *)
        error "Unexpected argument: $1"
        ;;
    esac
  done
  
  ensure_project_root
  
  # Detect project name from App directory
  local name=""
  for f in App/*App.swift; do
    if [[ -f "$f" ]]; then
      name=$(basename "$f" App.swift)
      break
    fi
  done
  
  if [[ -z "$name" ]]; then
    error "Could not detect project name. Ensure App/<Name>App.swift exists."
  fi
  
  # Try to detect bundle ID from existing Info.plist
  local bundle_id="${DEFAULT_BUNDLE_ID_PREFIX}.$(to_lower "$name")"
  
  info "Detected project: ${name}"
  generate_xcode_project "$name" "$bundle_id" "$deployment_target" "$org"
  
  echo
  success "Xcode project generated!"
  echo
  info "Open with: open ${name}.xcodeproj"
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
    xcode)
      cmd_xcode "$@"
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
