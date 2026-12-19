# Cirrus user guide

Features, supported rclone actions, and screenshots.

[Back to README](../README.md)

## What It Does

Cirrus wraps rclone's CLI in a two-surface interface:

- **Tray popup**, Click the menu bar icon to see all your profiles with status badges, start/cancel jobs, and check last run times. Two clicks from icon to syncing.
- **Main window**, Full management interface with three tabs: Profiles (create, edit, delete, dry-run), History (per-profile run logs with syntax highlighting), and Settings (rclone path, version, config location).

### Key Features

- **Profile management**, Configure source and destination endpoints (local path or remote), rclone action (sync/copy/move/bisync/delete), ignore patterns, and extra flags per profile
- **Paste-to-create**, Paste an rclone command like `rclone sync ~/docs gdrive:backup --exclude "*.tmp"` and the parser auto-populates all form fields
- **Cron scheduling**, Visual builder or raw cron expression input. Jobs fire automatically while the app is running
- **Live log streaming**, Watch rclone output in real-time for running jobs
- **History & log viewer**, Per-profile run history with syntax-highlighted logs (red for errors, yellow for warnings)
- **Network detection**, Prevents job execution when offline
- **Status badges**, Color + SF Symbol shape indicators (green checkmark, red xmark, yellow clock) across tray popup, profile list, and history dropdown

### Supported rclone Actions

| Action | Behavior |
|--------|----------|
| `sync` | Make destination identical to source, deleting extra files on destination |
| `copy` | Copy files from source to destination without deleting anything |
| `move` | Move files from source to destination (deletes from source after transfer) |
| `bisync` | Bidirectional sync, keeps both source and destination in sync (auto-adds `--resync` on first run) |
| `delete` | Delete files on the remote matching the configured path |


## Screenshots

| Tray Popup | Profiles |
|:---:|:---:|
| ![Tray popup showing profiles with status badges and last run times](../screenshots/Screenshot%201.png) | ![Main window Profiles tab with sync configurations](../screenshots/Screenshot2.png) |

| History | Log Viewer |
|:---:|:---:|
| ![History tab with per-profile run history and status filters](../screenshots/Screenshot%203.png) | ![Log viewer with syntax-highlighted rclone output](../screenshots/Screenshot%204.png) |

| Profile Editor |
|:---:|
| ![Profile editor with source, destination, action, and ignore pattern configuration](../screenshots/Screenshot%205.png) |

