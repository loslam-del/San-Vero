# San Vero — open-world sandbox feature parity plan

San Vero is an original game. This plan targets comparable *gameplay categories and player-facing quality* to Dude Theft Wars; it does not copy proprietary code, exact character designs, maps, textures, UI artwork, sounds, names, or extracted game assets.

## Visual direction
- Bright, readable, stylized low-poly/cartoon 3D with rounded silhouettes and strong material separation.
- Consistent scale for characters, doors, furniture, vehicles, roads, and buildings.
- PBR-ready materials, varied facade palettes, glass, signs, street furniture, foliage, decals, sky, fog, and time-of-day lighting.
- Distinct original San Vero landmarks and district identities.
- Stable third-person follow camera with collision, adjustable sensitivity and distance, and no yaw drift.

## Gameplay systems
- On-foot movement: walk, sprint, jump, crouch, interact, animation state machine.
- Vehicles: enter/exit, multiple vehicle classes, steering, braking, reverse, suspension feel, damage state, traffic and parked vehicles.
- Interactions: doors, shops, pickups, seats, usable props, dialogue.
- Items: inventory, equipment slots, consumables, collectables, and contextual interaction prompts.
- NPC life: pedestrian routes, schedules, reactions, conversations, ambient activities, and traffic rules.
- Wanted/police loop: readable alert level, search, pursuit, cooldown and safe escape rules.
- Missions: task markers, objectives, rewards, optional activities and replayable challenges.
- Economy: currency, shops, vehicle purchases, repairs, cosmetics and save persistence.
- Player feedback: health/stamina/needs, map/minimap, objective tracker, interaction hints, pause/settings and mobile control customization.
- World ambience: day/night, weather variation, traffic, pedestrians, radio/music controls and ambient sound.

## Android quality requirements
- Touch-first layout with independently usable movement, camera, action, jump, sprint, and driving controls.
- UI scales to portrait/landscape safe areas and different aspect ratios.
- Performance budgets for visible NPCs, vehicles, shadows, physics bodies, and draw calls.
- Graphics presets (Low / Medium / High), adjustable shadows, effects, and camera sensitivity.
- No feature is considered complete until the Godot headless validation and Android APK workflow pass; gameplay behavior still needs device testing.

## Implementation order
1. Stabilize camera, player scale/animation, imported model bounds, collisions, and building entrances.
2. Upgrade the art pipeline and replace remaining primitive placeholder models with licensed original assets.
3. Complete vehicle handling, traffic, and enter/exit interactions.
4. Add inventory, item use, interaction prompts, and player status HUD.
5. Add police/wanted gameplay, missions, shops, and economy.
6. Add weather, audio ambience, map polish, settings, graphics presets, and performance profiling.

## Current baseline
The existing project already contains a procedural island/city, imported Kenney model loading, player and NPC movement, vehicles, shops/interiors, day/night, touch HUD, pickups, secrets, and save/menu systems. These systems must be consolidated and polished rather than duplicated with parallel implementations.
