# San Vero — Miku open-world prototype

San Vero is a Godot 4 third-person urban sandbox prototype. Miku Nakano is the only imported character model and is preserved at:

`res://assets/characters/anime_npcs/miku_nakano.glb`

## Current foundation

- Third-person Miku player controller.
- Keyboard movement, sprinting, jumping and mouse camera control.
- On-screen touch controls and swipe camera look for Android.
- A small procedural city block with roads, buildings, lighting and simple scenery.
- Optional animation lookup for idle, walk and run clips in the imported model.

## Controls

- **WASD / arrow keys** — move
- **Mouse** — rotate camera
- **Shift** — sprint
- **Space** — jump
- **E** — interaction placeholder
- **Escape** — release/capture mouse

On Android, use the on-screen movement, sprint and jump buttons; drag on the right side of the screen to rotate the camera.

## Run

Open the project in Godot 4 and run `res://scenes/main.tscn`.

## Next development milestones

1. Validate Miku's scale, facing direction, rig and animation names in Godot.
2. Add enterable vehicles and driving.
3. Expand the city with interiors, roads, pedestrians and activities.
4. Add save data, settings and polish for Android.

This branch is an initial exploration foundation, not a finished game. The project has not yet been runtime-tested in the Godot editor.
