# San Vero — canonical design specification

This document consolidates the user's approved answers from questions 1–100 and earlier project discussions. If a future feature conflicts with this document, preserve the approved canon or ask before changing it.

## Core identity
- Original 3D open-world single-player sandbox/adventure for Android.
- Unity 6 is the intended implementation direction; the existing Godot prototype on `main` is preserved as a reference.
- Landscape orientation; first-person camera.
- Bright, saturated, detailed cartoon-realistic visual direction with modern architecture.
- Funny, chaotic street atmosphere balanced with a meaningful mystery story.
- High priority on model quality, architectural detail, materials, interiors, vehicles, character animation and physics—not merely anti-aliasing.
- The city should feel active, but not overcrowded. Random street events are frequent.
- Strong player freedom; story is optional alongside sandbox activities.

## City geography
- San Vero mysteriously appeared in 1476 and is independent of every state.
- A large peninsula, sea on three sides, connected to Eurasia by one enormous automobile bridge.
- The bridge leads to a closed/restricted territory; the player cannot leave the playable city through it.
- Large city with spacious districts and 8–12 major districts.
- Small modern business skyline, small historic district, mixed affluent district, small poorer district, large industrial zone, port with cargo and tourist areas, two large beaches, tourist district with hotels and entertainment.
- Several large parks, small canals, many accessible rooftops, no surrounding islands.
- A small city airport and freight-only railway.
- Several major underground environments: metro, tunnels, sewers and bunkers.
- Full metro network with 11–20 stations; trains run automatically on a timetable. Only major stations need distinct bespoke designs.
- Grand central square with fountains and monuments.
- The abandoned gold mine is beneath the old district and is reached through the metro. Exact entrance puzzle/route remains undecided.
- The mine is a large underground complex and the most memorable district/location.

## Buildings and city services
- Modern architecture dominates; nearly every building should have a unique identity.
- Mix of detached houses, apartment buildings and larger residential complexes.
- Player can enter practically all buildings.
- Interiors should have medium detail overall, with bespoke detail for important places.
- Player can buy houses/apartments, rent available homes, repair, remodel and furnish their home.
- Many types of shops, several huge malls, cafes, restaurants and food venues.
- Ordinary small gas stations.
- Garages support repairs, tuning, appearance changes and performance upgrades.
- Several hospitals.
- Police use a wanted-star system inspired by the broad readability of Dude Theft Wars.
- Fire service has a simplified callout/response system.
- Schools and universities are visitable and have activities.
- Many different jobs can be taken.
- Cinemas, arcades, amusement parks, water parks, sports facilities and clubs.
- All available hotel rooms can be rented/used.
- Public transport: buses, trams, taxis and metro.

## Main cast and story canon from earlier chats
- Niko, Sunny and Miku are friends and share a cluttered home.
- The house can be cleaned, repaired, upgraded and furnished as story progress continues.
- The existing project notes describe three distinct playable heroes: Niko is balanced, Sunny is nimble and small, Miku is observant. Character switching and character-specific exploration/puzzles were previously planned; reconcile this with the latest approved answer that the player begins as a predefined main hero. Do not assume character switching is removed without asking.
- A criminal gang and the abandoned mine are major story threads.
- The mine was abandoned after reports of an unknown creature. It may be real or a legend; keep the mystery unresolved until the story reveals it.
- Story tone balances absurd humor and serious mystery.

## Player and life simulation
- The player character is predefined; body/face are not customizable. Clothing can be changed.
- Outfit selection has many ready-made looks; clothes can be purchased, found and unlocked through tasks.
- Accessories are limited to hats/headwear and glasses.
- Progression has full levels and skills; attributes depend on learned skills.
- Health recovery: food, rest and hospitals.
- Sleep is an optional activity, not a mandatory survival meter.
- Food gives temporary bonuses rather than imposing a mandatory hunger system.
- Most pedestrians can be spoken to. NPCs have daily routines and jobs, shopping, rest and walks.
- Friendship system with NPCs; only story companions can accompany the player.
- Cats and dogs can be fed, petted and played with.
- Many realistic character animations; sitting, lying down, dancing, using objects, gestures and facial expressions.
- A dedicated emote wheel.
- In-game smartphone with apps; the exact app selection from question 97 remains unanswered.
- Player earns and spends money; everyday activities include sport, walking, shopping and leisure.
- The user's answer to question 100 was that the already established freedom level is sufficient; do not add another complexity layer without need.

## Smartphone and PC systems from prior chats and existing prototype
- The smartphone and home PC are actual gameplay systems, not decorative props.
- Smartphone has app catalog, app sizes, finite storage, install/uninstall and hardware limitations. The earlier prototype began with 128 GB; a previous discussion requested moving the intended starting storage to 256 GB. Resolve in implementation in favor of 256 GB unless the user corrects it.
- Phone app catalog may include map, messages, camera/gallery, music, marketplace, bank, contacts, calendar, notes, weather, flashlight, compass and voice memo. The exact question-97 selection is still open.
- Home PC has finite SSD storage, RAM, CPU and GPU. Programs have storage and hardware requirements. Incompatible software cannot be installed/launched.
- The earlier PC prototype began with 512 GB SSD and 8 GB RAM; the user previously discussed 1 TB SSD and 32 GB RAM as requirements for the high-end San Vero World Editor app.
- PC components can be upgraded: SSD, RAM, CPU, GPU. Devices can wear down; player can self-maintain or pay a technician.
- The previous Godot prototype already has data logic for devices, apps, phone model collection, phone cosmetics, repairs, component upgrades, storage limits and save persistence. Port and improve these systems rather than discard them.
- In-game computer should eventually have a desktop interface and usable programs; the old prototype explicitly noted this as incomplete.

## Other previous systems to preserve as design requirements
- Touch-friendly inventory with items, equipment, implants, food, evidence, quest items and clothing; quick slots, search, filters, sorting and home storage.
- Quest journal with main story, side quests, mysteries, evidence archive, character stories and completed entries.
- Secret cybernetic auctions with original fictional implants; upgrades should be fictional gameplay mechanics, balanced with trade-offs.
- Original smartphone collection/store with fictional manufacturers and models, cases and wallpapers.
- Music player that can scan the user's added music files, play/pause, skip tracks and advance automatically.
- Three local save slots were prototyped in Godot; preserve robust save/load in Unity.
- Random city anomalies and discoveries.
- Large NPC population and daily schedules; scale population carefully for Android.
- Enterable buildings, interactive interiors, drivable vehicles, waterfront/boats, destructible props and physics sandbox.
- Police wanted-star system, simplified fire response, hospitals and city services.
- A beta-test panel and diagnostic report are desirable for later testing.

## Current Unity implementation status (not yet device-tested)
- First-person movement, landscape setup and basic Android touch controls are implemented.
- The generated first district now includes roads, crossings, lamps, a park, canal, beach, harbor pier, ocean edges and a closed bridge approach.
- Generated buildings have hollow entrance shells, basic interior surfaces and hinged doors.
- Building facades now use framed glazing, mullions and a limited procedural balcony variation; this is still generated placeholder architecture, not final bespoke art.
- An ambient city-life prototype spawns 16 roaming residents and four friendly cats/dogs. Residents use simple procedural limb motion and basic local time-of-day routines (workday, evening break, night/home), and can be spoken to for short dialogue and Observation experience; pets respond to interaction. Full work/shopping schedules, persistent relationships, complex pathfinding and companion behaviour are not implemented.
- A small set of generated cars can be entered and driven with WheelCollider physics and Android touch controls.
- Smartphone and home-PC prototype screens support app installation, storage limits, hardware checks, paid repairs and paid PC upgrades.
- Money, skill progression, wanted level and three local save slots have persistent data foundations.
- A first story-flow prototype now includes Sunny and Miku interaction actors, five sequential Chapter 1 objectives, locally persisted campaign progress, a mission journal, a city map with player and objective markers, and a hero selection panel.
- A main-menu shell now presents New Game, Continue, Settings and a News / Patch Notes feed. The feed labels the current milestone Alpha 2 and distinguishes implemented features from planned work.
- A first gameplay HUD presents health, money, wanted stars, a mission compass with live waypoint distance, a player-heading mini-map with the active objective marker, city time and weather, and quick access to map, journal, hero selection and pause. The pause flow supports resume, save, patch notes and returning to the main menu.
- Sunny and Miku have a prototype friendship meter, repeatable short conversations with a cooldown, and Observation skill rewards.
- Versioned save slots preserve player position, money, wanted heat, story objective, selected hero, secret discovery, health, recovery checkpoint, city time and friendship values, with defaults for earlier save formats. Continue selects the newest valid slot.
- Returning to the main menu or pausing freezes the world simulation and hides in-game device, map and save overlays.
- The settings page has persistent master volume, graphics quality, control-hint and mini-map options.
- A first autonomous traffic layer populates central and outer district road loops with 14 moving cars, visual wheel rotation and simple spacing/braking behavior. It remains a prototype and is not yet a full traffic-light, lane-change or navigation simulation.
- Ambient residents have synchronized arm-and-leg walk cycles and larger schedule-based activity areas. Their daily routines are still lightweight local simulations rather than full navigation across the city.
- Player health now has fall damage, a short recovery/respawn flow and a central-plaza first-aid kiosk. Treatment costs $25, restores up to 40 health and establishes a checkpoint. No graphic injury presentation is used.
- New Game resets campaign/economy/wanted/health/time/player state and the recovery checkpoint but preserves existing save slots. Continue chooses the newest valid save by timestamp.
- Niko, Sunny and Miku can be selected as hero profiles. Current prototype abilities are Niko focus, Sunny movement boost/dash and Miku clue reveal; these are gameplay foundations, not finished character-specific animation sets or fully distinct playable models.
- The first chapter includes a small underground metro chamber reached through a scripted transition from the sealed terminal. The full 11–20-station network, timetable-driven trains, physical station traversal and full gold-mine complex are not implemented.
- The story and hero systems are prototype systems, not a finished multi-chapter campaign: dialogue, branching choices, cutscenes, final Niko/Sunny/Miku character models, Miku's final approved likeness, companion AI and complete mission content remain unfinished. The new front-end and HUD are first-pass functional layouts; they still need device/aspect-ratio testing, visual refinement and final art integration. These are not final production-quality assets or a complete game. They still require Unity Editor compilation, Android builds, on-device testing, balancing and replacement/refinement of placeholder art.

## Development principles
1. Do not overwrite or delete the Godot prototype on `main`.
2. Build the Unity version incrementally in `UnityProject/` on the `unity-foundation` branch.
3. Keep a working playable slice at every milestone.
4. Clearly distinguish implemented, partial, planned and untested features.
5. Never claim an APK was built or tested unless an actual build and device/runtime test occurred.
6. Replace procedural blockout visuals with bespoke assets as the art pipeline progresses; facade details in code are a starting point, not final production art.


## First Alpha release gate
The first alpha is not considered released until the Unity 6 project imports and compiles, an arm64 Android APK exports and installs, and a real-device smoke test verifies first launch, touch controls, vehicles, interactions, one complete Chapter 1 objective, first-aid/recovery, three save slots, newest-save continue, and pause/resume. Crashes, soft-locks, broken touch controls or missing critical assets block the release. Device performance, memory and thermal behaviour must be recorded before wider distribution.
