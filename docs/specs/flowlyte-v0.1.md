## Flowlyte v0.1 Spec

### Product Positioning

Flowlyte / 流境 is a lightweight native macOS white noise player for focus, rest, and short relaxation sessions

The app should feel calm, focused, and minimal, with the main experience centered on sound playback rather than a large audio library or productivity system

### Release Scope

Version `0.1.0` ships with 9 offline soundscapes:

- Rain / 雨天
- Ocean Waves / 海浪
- Stream / 溪流
- Forest / 森林
- Thunderstorm / 雷雨
- Fireplace / 壁炉
- Wind / 风
- Fan / 风扇
- Cafe / 咖啡馆

The first release intentionally excludes Train, Pink Noise, Brown Noise, and White Noise

### UX Principles

- The main window is an immersive player with a full-window soundscape background
- Playback controls stay simple: previous, next, play, pause, volume, and remaining time
- Settings are opened as an overlay panel and should not be permanently visible
- The menu bar popover is a compact quick player, not a second full app window
- Clicking the menu bar icon should open only the popover, not force the main window forward
- The app should remain usable without onboarding, account setup, or external content loading

### Audio Principles

- Runtime playback uses local bundled audio only
- Audio files should be loop-ready and use a consistent app format
- Playback should avoid obvious loop seams, harsh peaks, and sudden volume jumps between soundscapes
- Build and release scripts must not regenerate audio automatically
- Source audio processing is a local developer workflow, not part of normal user installation

### Language Strategy

- Supported UI languages are Chinese and English
- Default language is Chinese
- UI copy should not mix Chinese and English in the same visible label except for product naming or language selector options
- Language, volume, selected soundscape, visible soundscapes, and timer settings persist through `UserDefaults`

### Release Strategy

- Public distribution uses GitHub Releases
- The user-facing download asset is the DMG file
- GitHub automatically provides source code archives
- The App Store is out of scope for v0.1
- Developer ID signing and Apple notarization are out of scope for v0.1
- README should mention the macOS security prompt briefly, without turning installation into an internal release guide

### Technical Boundaries

- SwiftUI owns the main window, settings overlay, and player UI
- AppKit owns the menu bar status item and popover integration
- AVFoundation owns local audio playback
- `Sources/Flowlyte/Resources/Audio` contains packaged audio assets
- `Sources/Flowlyte/Resources/Backgrounds` contains packaged background images
- `media/` contains public README screenshots and icon previews
- `_local/` contains ignored local working material and should not be committed
- `dist/` contains generated release artifacts and should not be committed

### Verification Checklist

Before each release:

- Run `swift build`
- Run `python3 Tests/ProjectStructure/test_flowlyte_project.py -v`
- Run `./tools/scripts/create_dmg.sh <version>`
- Verify the DMG with `hdiutil verify dist/Flowlyte-<version>.dmg`
- Mount the DMG and confirm it contains `Flowlyte.app` and an `Applications` symlink
- Verify the bundled app with `codesign --verify --deep --strict`
- Confirm README screenshots render from committed `media/` files
- Confirm README, `CHANGELOG.md`, `Info.plist`, Xcode marketing version, tag, and Release version all match
