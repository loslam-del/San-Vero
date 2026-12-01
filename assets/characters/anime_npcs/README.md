# Anime NPC models

The Android build downloads nine rigged anime-style VRM characters from Broadside 2037 and places them here as `.glb` files before Godot imports the project. The current character set includes blue-haired and pink-haired anime avatars with humanoid rigs and facial expressions. The project also retains `miku_nakano.glb` supplied by the project owner.

The Broadside models are marked CC0 1.0 on their individual character pages. Model names, source pages and licence notes are recorded in `assets/ATTRIBUTION.md`. The download script validates each archive and checks that the extracted file has a GLB container header.

Godot imports the VRM's underlying glTF/GLB mesh and skeleton. VRM-specific expressions and spring-bone extensions may not be fully interpreted by the standard Godot importer; NPC locomotion and gestures use the game's animation fallback if no compatible animation clip is present.


## Playable roster

The character selection includes Darkness Shibu and Sakurada Fumiriya as male characters, plus Vivi and Victoria Rubin. Four unique cards are available in a horizontal swipe row; three fit on screen at once.
