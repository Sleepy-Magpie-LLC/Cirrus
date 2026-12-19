# Cirrus development

Requirements, building, testing, architecture, project layout, and releases.

[Back to README](../README.md)

## Requirements

- **macOS 14.0** (Sonoma) or later
- **Xcode 16.3** or later (for building)
- **rclone**, Cirrus auto-detects rclone in your PATH on first launch, or you can point it to a binary manually in Settings. You can also install rclone to `~/.local/bin` from within the app.
- **XcodeGen**, Used to generate the Xcode project from `project.yml`

## Building

### 1. Install XcodeGen

```bash
brew install xcodegen
```

### 2. Generate the Xcode project

```bash
cd Cirrus
xcodegen generate
```

### 3. Build

Open `Cirrus.xcodeproj` and build with Cmd+B, or build from the command line:

**Debug build:**

```bash
xcodebuild -project Cirrus.xcodeproj -scheme Cirrus -configuration Debug build
```

**Release build:**

```bash
xcodebuild -project Cirrus.xcodeproj -scheme Cirrus -configuration Release build
```

### 4. Find the built app

Both builds output to Xcode's DerivedData directory. To find the `.app` bundle:

```bash
# Debug
open $(xcodebuild -project Cirrus.xcodeproj -scheme Cirrus -configuration Debug -showBuildSettings | grep -m1 'BUILT_PRODUCTS_DIR' | awk '{print $3}')

# Release
open $(xcodebuild -project Cirrus.xcodeproj -scheme Cirrus -configuration Release -showBuildSettings | grep -m1 'BUILT_PRODUCTS_DIR' | awk '{print $3}')
```

The app bundle is at `Cirrus.app` inside that directory. For a distributable release, copy `Cirrus.app` from the Release build output to `/Applications` or wherever you'd like.

The default DerivedData paths are:

```
~/Library/Developer/Xcode/DerivedData/Cirrus-{hash}/Build/Products/Debug/Cirrus.app
~/Library/Developer/Xcode/DerivedData/Cirrus-{hash}/Build/Products/Release/Cirrus.app
```

### 5. Run

Run from Xcode (Cmd+R) or double-click `Cirrus.app` from the build products directory. The app starts silently in the menu bar, look for the cloud icon in your menu bar, not in the Dock.

## Running Tests

Tests use Apple's Swift Testing framework (`@Test`, `#expect()`).

```bash
xcodebuild test -project Cirrus.xcodeproj -scheme CirrusTests -destination 'platform=macOS'
```

Or run from Xcode via Cmd+U.

## How It Works

### Architecture

Cirrus is a thin orchestration layer. It doesn't process files, it assembles rclone commands from profile configurations and manages the execution lifecycle.

```
Menu Bar Icon (NSStatusItem)
    │
    ├── Tray Popup (NSPanel + SwiftUI)
    │     └── Profile rows with Start/Cancel/History
    │
    └── Main Window (SwiftUI Window)
          ├── Profiles Tab, CRUD, paste-to-create, dry-run
          ├── History Tab, per-profile run list, log viewer
          └── Settings Tab, rclone path, version, config directory
```

### Data Flow

Five `@MainActor @Observable` manager classes share state across both UI surfaces:

| Class | Responsibility |
|-------|---------------|
| `AppSettings` | rclone path, config directory, version detection |
| `ProfileStore` | Load/save/delete profiles as individual JSON files |
| `JobManager` | Spawn rclone `Process` instances, track running jobs, capture output |
| `LogStore` | JSON log index + raw log files per execution |
| `ScheduleManager` | 5-second evaluation loop, cron expression matching, persisted fire dates |

### File Storage

All data lives in `~/.config/cirrus/` by default (configurable in Settings):

```
~/.config/cirrus/
├── settings.json              # App settings (rclone path, config dir)
├── schedule-state.json        # Last fire dates for scheduled jobs
├── profiles/
│   ├── {uuid}.json            # One file per profile
│   └── ...
└── logs/
    ├── index.json             # Log entry metadata (profile, status, duration)
    └── runs/
        ├── {profileId}_{timestamp}.log   # Raw rclone output
        └── ...
```

Profile JSON files are written atomically (temp file + rename) to prevent corruption.

### Job Execution

When you start a job:

1. Profile config is snapshotted (value-type copy), edits during execution don't affect the running job
2. Ignore patterns are written to a temp filter file
3. rclone is spawned via Swift `Process` with stdout/stderr pipes
4. Output streams to the UI in real-time and is appended to a log file
5. On completion, the log entry is finalized with status and duration
6. The temp filter file is cleaned up

### Scheduling

The `ScheduleManager` runs a 5-second evaluation loop while the app is running. For each profile with an active schedule, it calculates the next fire date from the cron expression and triggers `JobManager` when due. Last fire dates are persisted to `schedule-state.json` so jobs don't re-fire on app restart.

### Quit Behavior

- Closing the main window keeps the app running in the menu bar
- Quitting shows a confirmation dialog warning about running jobs and active schedules
- On quit, all running rclone processes are terminated

## Project Structure

```
Cirrus/
├── project.yml                # XcodeGen project definition
├── Cirrus/
│   ├── CirrusApp.swift        # App entry point, dependency wiring
│   ├── AppDelegate.swift      # NSStatusItem, tray popup, quit handling
│   ├── Models/                # Profile, Endpoint, CronSchedule, JobRun, LogEntry, JobStatus, AppSettingsModel
│   ├── Stores/                # AppSettings, ProfileStore, JobManager, LogStore, ScheduleManager
│   ├── Services/              # RcloneService, RcloneCommandParser, FilterFileWriter
│   ├── Utilities/             # CronParser, AtomicFileWriter, CirrusError, NetworkMonitor, JSONCoders, String+ANSI
│   └── Views/
│       ├── TrayPopup/         # TrayPopupPanel, TrayPopupView, TrayPopupState, PopupProfileRow, PopupEmptyState
│       ├── MainWindow/
│       │   ├── MainWindowView
│       │   ├── Profiles/      # ProfileListView, ProfileFormView, EndpointFormSection, ActionSelectorView, PasteCommandView
│       │   ├── History/       # HistoryTabView, HistoryRunRow, LiveLogView, LogViewerSheet
│       │   └── Settings/      # SettingsTabView
│       └── Components/        # StatusBadge, CronBuilderView, GUIProfileRow
└── CirrusTests/               # Mirror of source structure with Swift Testing tests
```

## CI/CD

A GitHub Actions workflow (`.github/workflows/release.yml`) handles releases via manual dispatch:

1. Takes a semver version number as input (and optional build number)
2. Updates `project.yml` with the new version/build
3. Generates the Xcode project, builds a Release binary
4. Packages `Cirrus.app` into a zip archive
5. Commits the version bump, creates a git tag, and publishes a GitHub Release with the zip attached


## License

This project is not yet licensed. All rights reserved. (Note: the repo now ships a LICENSE file, Fair Core License FCL-1.0-ALv2. See the README footer.)
