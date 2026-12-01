# San Vero — Godot migration

The active development branch is **godot-rebuild**. The Unity prototype remains preserved on **unity-foundation**; it is not deleted or overwritten.

## Engine and target

- Godot 4.5, GDScript, 3D.
- Android-first, landscape orientation.
- Mobile renderer: GL Compatibility.
- Android export: ARM64 debug APK, package ID `com.sanvero.game`.
- Build and parser checks run in GitHub Actions; no desktop editor is required on the player's phone.

## Existing Godot foundation

The repository already contained a Godot prototype at its root. The migration uses that project as the starting point rather than throwing away its existing gameplay work. It currently includes a procedural 3D city/island, third-person player controller, touch joystick and buttons, camera swipe input, vehicles, pedestrians with daily schedules, shops and interiors, city jobs, secrets, random events, device menus, music controls, and save data.

These are prototype systems and still require in-engine validation, art upgrades, performance profiling, and gameplay testing on Android. A successful static parse or APK export is not proof that every feature works correctly on a physical device.

## Canonical San Vero setting

San Vero mysteriously appeared in 1476 and is independent. It occupies a large peninsula bordered by sea on three sides and is connected to Eurasia by one enormous road bridge. The bridge leads into a closed territory; it is not an ordinary way to leave the game world. The city has 8–12 major districts, an old town, business center, residential areas, poor quarter, industrial zone, cargo port, marina and resort, two large beaches, airport, parks, canals, rooftops, and a large underground network. The abandoned gold mine is accessed through the metro. Niko, Sunny, and Miku share a messy house that can be cleaned and upgraded.

## Cloud Android build

Open **Actions → Godot Android APK → Run workflow** on the `godot-rebuild` branch. The workflow uses a pinned Godot CI container with export templates and Android build tools. It runs an editor import/parser pass, launches the main scene headlessly for a short smoke test, exports an ARM64 debug APK, verifies the APK file, and uploads it as an artifact.

The APK is a development build, not a Play Store release. It uses a debug signing key and should only be installed for testing.

## Development rules

- Keep the Unity branch untouched.
- Keep Android controls usable with two thumbs and avoid requiring a keyboard.
- Prefer stylized, readable, coherent 3D models and real collision over piles of primitive placeholders.
- Build the world in staged chunks and use distance-based visibility/logic to protect Android performance.
- Do not claim a feature is tested on Android until a real device test has been completed.
