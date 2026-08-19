# Codex Meter

Codex Meter is a native macOS menu-bar app and WidgetKit extension for monitoring local Codex quota usage. It reads Codex session logs on your Mac, presents the current limits in a compact menu-bar dashboard, and publishes the same snapshot to desktop widgets.

The app runs as a menu-bar utility (`LSUIElement`) and does not remain in the Dock.

## Features

- Reads personal usage locally from `~/.codex/sessions/**/*.jsonl`.
- Displays weekly and rolling five-hour quota windows.
- Offers three purpose-built desktop widget layouts:
  - **Small:** personal quota ring only.
  - **Medium:** quota ring with reset, five-hour usage, and forecast details.
  - **Large:** full subscription and reset-forecast dashboard.
- Fetches community global-reset forecasts from `https://codex-reset.com/api/forecast`.
- Supports configurable menu-bar labels, refresh intervals, and used/available display modes.
- Can send local reminders before quota resets and alerts for forecast thresholds or official signals.
- Shares data with the sandboxed widget through a macOS App Group container.

## Privacy

Personal Codex usage is parsed locally and is not uploaded to the forecast service. The only remote request made by the app is for the public forecast data from `codex-reset.com`.

`codex-reset.com` is an independent community service and is not an official OpenAI service. Its forecast is a probability signal, not a guaranteed personal reset time.

## Requirements

- macOS 14 or later
- Xcode 16 or later
- Swift 6
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)
- An Apple Development signing identity for running the widget locally

Install XcodeGen with Homebrew:

```sh
brew install xcodegen
```

## Project setup

Generate and open the Xcode project:

```sh
xcodegen generate
open CodexMeter.xcodeproj
```

`CodexMeter.xcodeproj` is generated from `project.yml` and intentionally ignored by Git.

### Signing and App Group

The checked-in development configuration uses team ID `U4UX786NAL` and the macOS-style App Group identifier:

```text
U4UX786NAL.com.willdu.CodexMeter
```

When building with another Apple Developer team:

1. Change `DEVELOPMENT_TEAM` in `project.yml`.
2. Replace the team prefix in:
   - `Configuration/CodexMeter.entitlements`
   - `Configuration/CodexMeterWidget.entitlements`
   - `Sources/CodexMeterCore/SharedSnapshotStore.swift`
3. Run `xcodegen generate` again.

Both targets must use the same App Group identifier. The main app remains outside App Sandbox so it can read `~/.codex/sessions`; the widget stays sandboxed and reads only the shared snapshot.

## Build and run

Select the `CodexMeter` scheme in Xcode and run it on **My Mac**. After launch, the app appears in the menu bar.

To add a desktop widget:

1. Right-click the macOS desktop and select **Edit Widgets**.
2. Search for **Codex Meter**.
3. Choose the small, medium, or large layout.

The app must run at least once to create the shared widget snapshot.

Command-line build:

```sh
xcodebuild \
  -project CodexMeter.xcodeproj \
  -scheme CodexMeter \
  -configuration Debug \
  -derivedDataPath /tmp/CodexMeterDerivedData \
  -allowProvisioningUpdates \
  build
```

## Tests

The Swift package contains tests for session parsing, usage-window filtering, file-tail reading, and forecast calculations:

```sh
swift test
```

## Architecture

| Path | Responsibility |
| --- | --- |
| `Sources/CodexMeterCore` | Models, local session parsing, forecast client, and shared snapshot storage |
| `Sources/CodexMeterApp` | Menu-bar UI, settings, refresh orchestration, and notifications |
| `Sources/CodexMeterWidget` | Small, medium, and large WidgetKit layouts |
| `Configuration` | Info plists and signing entitlements |
| `Tests/CodexMeterCoreTests` | Core parser and forecast tests |
| `project.yml` | XcodeGen project definition and build settings |

The main app refreshes local and remote data, saves a `DashboardSnapshot` into the shared App Group container, and requests a WidgetKit timeline reload. The widget never reads Codex session files directly.

## Troubleshooting

### Widget appears empty

- Launch Codex Meter from the menu bar and allow one refresh to complete.
- Confirm that Codex has produced rate-limit events under `~/.codex/sessions`.
- Confirm that the app and widget entitlements contain the same App Group identifier.

### Widget does not show a new build

Stop old development copies before installing a new build. Multiple copies in `/Applications`, `~/Applications`, or Derived Data can register the same widget extension. After installing the intended copy, removing and adding the widget again will force macOS to discard an older archived timeline.

### App is not in the Dock

This is intentional. Codex Meter is configured as a menu-bar-only application and can be quit from its menu or settings panel.

## License

No license has been selected yet. All rights are reserved by the repository owner unless a license file is added.
