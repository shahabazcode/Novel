# novel — AGENTS.md

## Build & Run

- Open `novel.xcodeproj` in Xcode. Use `Cmd+R` or the Xcode build toolbar — there is no CLI build command.
- Targets: macOS 26.5, iOS 26.5, visionOS 26.5 (`SUPPORTED_PLATFORMS`). SDK is `auto`.

## Project Structure

```
novel.xcodeproj/        — Xcode project (no SwiftPM)
novel/
  novelApp.swift        — @main entrypoint
  ContentView.swift     — default ContentView
  Assets.xcassets/      — AppIcon, AccentColor
```

- All source files live under `novel/` and are auto-synced via Xcode file system synchronization (not manually added to pbxproj).

## Testing

No tests exist yet. `Cmd+U` would run none.

## Dependencies

None. No SwiftPM packages or CocoaPods.

## Key Settings

- Bundle ID: `com.moon.novel`
- App Sandbox: enabled (`ENABLE_USER_SELECTED_FILES = readonly`)
- Swift: defaults to `MainActor` global actor isolation (`SWIFT_DEFAULT_ACTOR_ISOLATION`)
- Deployment targets: all at 26.5

## Git

- Single commit (`Initial Commit`) on `main`. No branch convention established.
