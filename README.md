# Wild Dash (iOS — SwiftUI + SceneKit)

A vibrant 3D endless survival runner built with **SwiftUI**, **SceneKit**, and procedural **AVAudioEngine** audio — zero third-party packages or external 3D asset downloads required.

## Features
- **5 Playable Cartoonish Animal Heroes** (original Sonic-inspired silhouettes, stats & abilities):
  - **Dash** (Cobalt Fox) — *Spin Boost* (unlocked at start)
  - **Pip** (Tangerine Squirrel) — *Double Jump* (120 acorns)
  - **Bramble** (Emerald Gecko) — *Vine Shield* + bonus heart (220 acorns)
  - **Kodiak** (Crimson Bear) — *Boulder Smash* + bonus heart (340 acorns)
  - **Zephyr** (Solar Hawk) — *Acorn Pull* magnet aura (480 acorns)
- **3 Theme-Based Biomes** (choose a starting zone or enable **Expedition** mode to cycle seamlessly every 260m):
  - **Emerald Jungle** — palms, vines, rolling logs, spike barriers & tiki gates
  - **Frostpeak Mountain** — snow pines, peaks, ice spikes, falling boulders & snowdrifts
  - **Wild Canyon** — mesas, acacia trees, thorny walls, canyon arches & lava cracks
- **Survival & Juice:** Hearts, shield bubbles, heart berries, golden acorns, Sonic-style speed rings, near-miss callouts (`CLOSE CALL +25`), combo multiplier, incoming boulder warning triangles, screen shake, particle bursts, procedural sound effects, and haptics.
- **Dynamic Weather Particles:** Biome-reactive `SCNParticleSystem` emitters — diagonal rain in the Emerald Jungle, drifting snow in Frostpeak Mountain, and blowing sand in Wild Canyon.
- **Boss Chase Waves:** Every ~180–260m a biome boss (*Tiki Drone*, *Frost Titan*, or *Canyon Mech*) swoops ahead launching dodgeable rolling hazards for 13 seconds — survive to earn `+300` points and `+15` bonus acorns.
- **Daily Missions:** 3 rotating daily challenges with progress bars and claimable Golden Acorn rewards.
- **Custom App Icon:** 1024×1024 opaque PNG icon featuring Dash in the jungle bundled in `AppIcon.appiconset`.
- **Live 3D Menus:** Animated rotating hero pedestal on the Title and Character Select screens.
- **Persistent Progress:** Saves high score, best distance, acorns, unlocked heroes, daily missions, and settings via `UserDefaults`.

## Controls
- **Swipe Left / Right** — Switch lanes
- **Swipe Up** — Jump (double-jump with Pip or during Air Glide)
- **Swipe Down** — Spin-roll under overhead gates (or fast-fall in mid-air)
- **Double-Tap** (or tap circular ability button) — Activate hero special ability
- Optional **On-Screen Arrow Buttons** toggleable in Settings (handy in the Xcode Simulator)

## How to Run on a Mac (Xcode 15/16+)

### Option A: Using XcodeGen (Recommended)
```bash
brew install xcodegen
cd WildDash
xcodegen generate
open WildDash.xcodeproj
```
Select an iPhone Simulator (or your device) and press **Cmd + R**.

### Option B: Manual Xcode Project
1. In Xcode, create a new **iOS App** project named `WildDash` (Interface: **SwiftUI**, Language: **Swift**, Deployment Target: **iOS 16.0+**).
2. Drag the `WildDash/` source folders (`App`, `Models`, `Services`, `GameEngine`, `Views`) into the project target.
3. Press **Cmd + R**.

## Project Structure
```
WildDash/
├── project.yml                         # XcodeGen specification
├── .github/workflows/ios-build.yml     # Automated macOS simulator build check
└── WildDash/
    ├── App/WildDashApp.swift
    ├── Models/
    │   ├── AnimalCharacter.swift
    │   ├── BiomeTheme.swift
    │   └── GameModels.swift
    ├── Services/
    │   ├── GameStore.swift
    │   ├── AudioManager.swift
    │   └── HapticsManager.swift
    ├── GameEngine/
    │   ├── CharacterNodeBuilder.swift
    │   ├── BiomeEnvironmentBuilder.swift
    │   ├── GameSceneController.swift
    │   └── SceneKitGameView.swift
    └── Views/
        ├── ContentView.swift
        ├── TitleView.swift
        ├── CharacterSelectView.swift
        ├── GameHUDView.swift
        ├── PauseOverlayView.swift
        ├── GameOverView.swift
        └── SettingsView.swift
```

## Notes
- Built on Linux without Xcode, so automated compilation is configured via `.github/workflows/ios-build.yml` (`macos-15` runner) once pushed to GitHub.
