# San Vero — Unity 6 foundation

This folder is the separate Unity 6 development line. The existing Godot prototype on `main` is preserved and remains a reference for already explored systems.

## Target
- Unity 6 (6000.0.0f1), Android, landscape orientation.
- Original stylized 3D open-world sandbox set on the San Vero peninsula.
- First-person player camera and touch-first controls.
- Quality target: authored architectural silhouettes, facade depth, varied materials, readable streets, enterable interiors, character/vehicle assets and animation. Do not treat primitive grayboxes as finished art.

## Open in Unity
1. Clone the repository.
2. Open the `UnityProject` folder with Unity Hub using Unity 6.0 LTS.
3. Let Unity resolve packages and import assets.
4. Open Play Mode. `SanVeroBootstrap` creates a first playable city-slice at runtime.

## Current foundation
- Runtime bootstrap and a first-person controller.
- Landscape Android orientation and touch/mouse input.
- A generated first city slice with a central fountain plaza, roads, crosswalks, street lighting, a park, a canal, a beach, a harbor pier, visible ocean edges and a bridge approach.
- An ambient street-life pass with 16 roaming residents with basic time-of-day local routines and procedural walk cycles, short conversations that award Observation experience, and four friendly roaming cats/dogs that react when approached and interacted with.
- Hollow building shells with real entrance openings, basic interior spaces and hinged doors. Interact with doors using E on desktop or the on-screen action button.
- Five detailed prototype cars with four-wheel physics, enter/exit driving, desktop steering/throttle and Android touch driving controls.
- A small day/night cycle and dynamic clear/rain/fog/thunderstorm weather.
- Representative landmarks for Old Town, industrial zone, airport, hillside residences, South Quarter, marina resort and cargo port.
- A data layer for the in-game smartphone and home PC: app catalog, storage limits, PC RAM/CPU/GPU requirements, upgrades, condition and repair persistence.
- Persistent skill progression for Strength, Speed, Endurance, Agility, Driving and Observation.
- A five-star wanted-level state system, ready to connect to police response AI.
- A persistent money balance, paid device repairs and PC component upgrades.
- An in-game phone and home-computer prototype UI with installable apps, storage limits and hardware compatibility.
- Three local save slots, plus F5 quick-save and F9 quick-load on desktop. Continue now selects the newest valid slot; save data is validated before loading and includes the recovery checkpoint.
- A first playable story-flow foundation: Sunny and Miku story actors, five sequential Chapter 1 objectives, persistent quest progress, a mission journal, an in-game city map with player/objective markers, and a hero-selection panel.
- A front-end main menu with New Game, Continue, Settings and News / Patch Notes pages. The news feed identifies the current milestone as Alpha 2 and includes the earlier Alpha 1 foundation entry and an explicit development roadmap note.
- A first gameplay HUD with health display, money and wanted-star readouts, mission compass with live waypoint distance, a mini-map showing the player heading and active objective, city clock and live weather status, plus shortcuts to map, journal, hero selection and pause.
- Sunny and Miku now have a lightweight friendship progression (0–100), repeatable conversations with a cooldown, and small Observation skill rewards. Friendship values are included in versioned save slots.
- Save slots now preserve player position, money, wanted heat, campaign objective, selected hero, hidden-signal discovery, health, recovery checkpoint, city time and Sunny/Miku friendship. Versioned loading remains compatible with older save data.
- Added 14 autonomous ambient traffic cars across two closed road loops, with separate vehicle models, rotating wheels, lane-following movement and basic follow-distance braking.
- Added real fall-damage health logic, a short non-graphic recovery/respawn flow and a central-plaza first-aid kiosk. Treatment costs $25, restores up to 40 health and establishes a saved recovery checkpoint.
- The city simulation and gameplay overlays pause cleanly when returning to the main menu or opening pause.
- Settings now persist master audio volume, Unity graphics quality level, control hints and mini-map visibility.
- Three selectable hero profiles with distinct prototype abilities: Niko focus, Sunny movement boost/dash, and Miku clue reveal. Selection and campaign progress persist locally.
- A small underground metro-chamber story set piece and a scripted transition into/out of it for the first chapter. This is not yet the full 11–20-station metro or autonomous train network.
- Canonical design specification in `../SAN_VERO_DESIGN_SPEC.md`.

## Important boundaries
This is the start of the Unity implementation, not a finished open world. The generated city is an early architectural slice with facade detail; final bespoke character, vehicle, prop, texture and interior assets still need to be authored/imported. The phone and PC have working prototype interfaces, app installation and hardware checks, but individual app experiences and diegetic use at the home computer are not finished. Full 8–12-district coverage, traffic lights and city-wide traffic routing, detailed pedestrian schedules and friendship progression, complete multi-floor interiors, the full 11–20-station metro with autonomous trains, a traversable mine complex, the complete multi-chapter story, jobs, inventory, and final character/vehicle art remain future milestones. The current story actors and chapter flow are prototype placeholders, not final character models, voiced dialogue or a finished campaign. The menu, patch-note feed and HUD are functional first-pass UI layouts and still need visual polish, input testing at multiple Android aspect ratios and integration with finished game art. Current pedestrians and pets are an ambient prototype, not a complete life-simulation system. Android APK export and device testing have not yet been run. The first public alpha is not released yet. Before calling it alpha-ready, the Unity project must compile cleanly, export an arm64 Android APK, and pass an on-device smoke test for boot, controls, driving, interactions, story progress, save/load, pause/resume and recovery. No build is claimed until it has actually been produced and tested.

## Existing work
The Godot prototype on `main` contains reference implementations and design notes for the smartphone, PC hardware and apps, device repair, NPC schedules, vehicles, music, inventory, saves and other systems. Port those systems deliberately rather than deleting or silently replacing them.


## First Alpha release gate
The first alpha is a testable public milestone, not a feature-complete version. It must not be announced as released until all of these are verified:
- [ ] Unity 6 project imports and compiles without errors.
- [ ] Android arm64 APK exports successfully and installs on a real device.
- [ ] First launch, main menu, new game and continue work.
- [ ] Touch movement, camera look, jump, interaction and vehicle controls work together.
- [ ] At least one Chapter 1 objective can be completed from start to finish.
- [ ] First-aid, fall recovery, all three save slots and newest-save continue work.
- [ ] Pause/resume does not leave the simulation frozen or the player controls disabled.
- [ ] No blocking crashes, missing critical assets or soft-locks in the first playable route.
- [ ] A short device test records frame pacing, memory use and thermal behaviour before wider distribution.


## Building the Android APK
The supported Android build uses Unity 6.0.0f1 and targets arm64. GitHub Actions runs source validation first, then invokes `SanVero.Editor.BuildCommand.BuildAndroid` and uploads `UnityProject/build/Android/SanVero.apk` as the `San-Vero-Android-arm64` workflow artifact.

The repository owner must add these encrypted GitHub Actions repository secrets under Settings → Secrets and variables → Actions:
- `UNITY_LICENSE`: contents of the Unity Personal `.ulf` license file.
- `UNITY_EMAIL`: Unity account email.
- `UNITY_PASSWORD`: Unity account password. Never paste account credentials into chat or commit them to the repository.

Unity Personal licensing must be activated through Unity Hub on a computer. Sign in, open Preferences → Licenses, add/activate a free Personal license, and use the generated `Unity_lic.ulf` file. Store its contents as `UNITY_LICENSE`, and add the matching Unity account email/password as `UNITY_EMAIL` and `UNITY_PASSWORD` GitHub Actions secrets. Do not send those credentials in chat or commit them to the repository. GitHub-hosted manual activation-file generation is not supported by the retired GameCI activation action; the obsolete workflow has been removed. The build cannot bypass Unity licensing.

The build intentionally stops with a clear error if any required secret is absent. After adding them, run `Build San Vero Android APK (Unity 6)` manually from the Actions tab. The APK is not considered built until the Unity workflow succeeds and the artifact has been verified and installed on a real Android device.
