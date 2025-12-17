# project-create

A scaffolding tool for large-scale macOS SwiftUI applications with multi-window support.

## Features

- **Modular project structure** — scenes, components, services, and features
- **External templates** — easy to customize and override
- **Multi-window support** — proper scene definitions with menu commands
- **FocusedValue scaffolding** — cross-window communication patterns
- **Xcode project generation** — optional `.xcodeproj` creation
- **App icon support** — `.icns`, `.png`, and Apple's new `.icon` format

## Installation

```bash
# Clone or copy to your preferred location
cp -r project-create ~/.local/share/project-create

# Add to PATH (add to ~/.zshrc or ~/.bashrc)
export PATH="$PATH:$HOME/.local/share/project-create"

# Or create a symlink
ln -s ~/.local/share/project-create/project-create.sh /usr/local/bin/project-create
```

## Quick Start

```bash
# Create a new project with Xcode project and app icon
project-create init MyApp --xcode --bundle-id com.example.myapp --app-icon icon.png

# Navigate to project
cd MyApp

# Create additional scenes, components, services, features
project-create create scene Inspector --with-menus
project-create create component GradientButton --in Buttons
project-create create service CloudSync
project-create create feature DocumentEditor

# List current structure
project-create list
```

## Commands

### `init <ProjectName>`

Creates a new project structure.

```bash
project-create init MyApp [options]

Options:
  --bundle-id <id>          Bundle identifier (default: com.example.<n>)
  --output <path>           Output directory (default: ./<ProjectName>)
  --xcode                   Generate Xcode project
  --deployment-target <ver> Minimum macOS version (default: 14.0)
  --org <organization>      Organization name for Xcode
  --app-icon <path>         App icon file (see App Icons section below)
```

### `create scene <SceneName>`

Creates a new scene with associated files.

```bash
project-create create scene Inspector [options]

Options:
  --with-menus      Include menu commands file
  --with-viewmodel  Include a view model (default)
  --no-viewmodel    Exclude view model
```

### `create component <ComponentName>`

Creates a reusable UI component.

```bash
project-create create component IconButton [options]

Options:
  --in <Subfolder>  Place in Components/<Subfolder>/
```

### `create service <ServiceName>`

Creates a service class.

```bash
project-create create service CloudSync
```

### `create feature <FeatureName>`

Creates a complete feature module with views, models, and view models.

```bash
project-create create feature LayerEditor [options]

Options:
  --with-viewmodel  Include view model (default)
  --minimal         Skip view model
```

### `xcode`

Generates an Xcode project for an existing structure.

```bash
project-create xcode [options]

Options:
  --deployment-target <ver>  Minimum macOS version
  --org <organization>       Organization name
```

## App Icons

The `--app-icon` option supports three formats:

### `.icns` (Apple Icon Image)

Traditional macOS icon format. The file is copied directly and referenced via `CFBundleIconFile` in Info.plist.

```bash
project-create init MyApp --xcode --app-icon AppIcon.icns
```

### `.png` (PNG Image)

Provide a high-resolution PNG (ideally 1024x1024) and the script will:

1. Create an Asset Catalog (`Assets.xcassets`)
2. Generate all required icon sizes (16, 32, 128, 256, 512 at 1x and 2x) using `sips`
3. Configure the `AppIcon.appiconset` with proper `Contents.json`

```bash
project-create init MyApp --xcode --app-icon icon_1024.png
```

**Note:** Icon size generation requires `sips` (built into macOS). On other platforms, the source PNG is copied as-is.

### `.icon` (Apple Unified Icon)

Apple's new unified icon format (Xcode 15+ / macOS Sonoma+). This is actually a directory structure that gets copied into the Asset Catalog as `AppIcon.solidimagestack`.

```bash
project-create init MyApp --xcode --app-icon MyIcon.icon
```

## Project Structure

```
YourApp/
├── App/
│   ├── YourAppApp.swift
│   ├── AppDelegate.swift
│   ├── AppState.swift
│   └── WindowIdentifier.swift
├── Scenes/
│   └── Main/
│       ├── MainScene.swift
│       ├── MainContentView.swift
│       ├── MainMenuCommands.swift
│       └── ViewModels/
├── Features/
├── Components/
│   ├── Buttons/
│   ├── Panels/
│   ├── Controls/
│   └── Modifiers/
├── Services/
├── Models/
├── Utilities/
│   ├── Extensions/
│   └── Helpers/
└── Resources/
    ├── Info.plist
    ├── YourApp.entitlements
    └── Assets.xcassets/        # Created when using --app-icon with .png
        └── AppIcon.appiconset/
```

## Customizing Templates

Templates are searched in the following order:

1. `.project-create/templates/` — Project-local overrides
2. `~/.config/project-create/templates/` — User overrides
3. `<script>/templates/` — Bundled defaults

### Template Syntax

Templates support simple placeholders and conditional blocks:

```swift
// Simple replacement
struct {{NAME}}View: View { ... }

// Conditional blocks
{{#WITH_VIEWMODEL}}
@StateObject private var viewModel = {{NAME}}ViewModel()
{{/WITH_VIEWMODEL}}
```

### Available Variables

| Variable | Description |
|----------|-------------|
| `{{NAME}}` | PascalCase name |
| `{{NAME_LOWER}}` | lowercase name |
| `{{PROJECT_NAME}}` | Project name (init only) |
| `{{YEAR}}` | Current year |
| `{{#WITH_MENUS}}` | Conditional: menus enabled |
| `{{#WITH_VIEWMODEL}}` | Conditional: viewmodel enabled |

### Creating Custom Templates

Copy the bundled templates to your user config:

```bash
mkdir -p ~/.config/project-create/templates
cp -r /path/to/project-create/templates/* ~/.config/project-create/templates/
```

Then modify as needed. Your templates will take precedence.

## Code Style

Generated code follows these conventions:

- 2-space indentation
- Allman-style braces (`else` on its own line)
- Comprehensive doc blocks
- MARK comments for IDE navigation
- SwiftUI previews included

## License

MIT
