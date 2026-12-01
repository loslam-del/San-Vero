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
- A generated first city slice with a central fountain plaza, roads, sidewalks, facade-detailed buildings and a bridge approach.
- A small day/night cycle.
- A data layer for the in-game smartphone and home PC: app catalog, storage limits, PC RAM/CPU/GPU requirements, upgrades, condition and repair persistence.
- Persistent skill progression for Strength, Speed, Endurance, Agility, Driving and Observation.
- A five-star wanted-level state system, ready to connect to police response AI.
- Canonical design specification in `../SAN_VERO_DESIGN_SPEC.md`.

## Important boundaries
This is the start of the Unity implementation, not a finished open world. The generated city is an early architectural slice with facade detail; final bespoke character, vehicle, prop, texture and interior assets still need to be authored/imported. The device system currently provides data and compatibility rules, not the finished phone/desktop interfaces. Android APK export and device testing have not yet been run. No build is claimed until it has actually been produced and tested.

## Existing work
The Godot prototype on `main` contains reference implementations and design notes for the smartphone, PC hardware and apps, device repair, NPC schedules, vehicles, music, inventory, saves and other systems. Port those systems deliberately rather than deleting or silently replacing them.
