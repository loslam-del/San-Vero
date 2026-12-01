# Anime NPC models

The game scans this folder for `.glb` files and uses each model as a pedestrian character. The current repository contains one model: `miku_nakano.glb`, so the 16 test NPC slots currently reuse Miku. Add more distinct, rigged humanoid `.glb` models here to create a varied anime crowd.

For reliable animation, use a humanoid model with a `Skeleton3D` and embedded textures. Keep the creator and licence details in `assets/ATTRIBUTION.md`.

The game also has a stylized anime fallback so NPCs remain visible if a model fails to import. That fallback is not a substitute for adding more real character models.
