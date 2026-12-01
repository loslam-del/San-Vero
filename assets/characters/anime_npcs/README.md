# Anime NPC models

Drop anime-style character models in this folder. The game scans this folder
when it creates the pedestrian crowd.

## Supported format

- Use **.glb** files (binary glTF) with textures embedded.
- One character per file.
- Use humanoid models with a Skeleton3D if you want the procedural pose
  animation system to animate the body.
- Give files simple names, for example `npc_01.glb`, `npc_02.glb`.
- Add several different models; the game cycles through every .glb found here
  to populate the 100-person crowd.
- Keep source/licence information alongside your assets and record required
  attribution in `assets/ATTRIBUTION.md`.

The old Kenney mini-character models are no longer used for pedestrians.
If this folder contains no valid .glb models, pedestrians are not spawned
instead of showing the old blocky placeholders.

## Miku is separate

Put your Miku model in `assets/characters/miku/miku.glb`.
