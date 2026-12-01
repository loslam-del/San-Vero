# Third-party 3D assets

San Vero uses selected Kenney 3D models under the Creative Commons CC0 1.0 Universal dedication.

Included packs:
- Kenney City Kit Commercial — commercial building models.
- Kenney City Kit Suburban — residential building models.
- Kenney Car Kit — civilian vehicle models.
- Kenney Mini Characters — pedestrian character models.

Original asset pages:
- https://kenney.nl/assets/city-kit-commercial
- https://kenney.nl/assets/city-kit-suburban
- https://kenney.nl/assets/car-kit
- https://kenney.nl/assets/mini-characters

The selected GLB files are mirrored in the public repository Hidencod/tge-assets at pinned commit
e5bd31ec8b339b25d66dd5816a21dd517bd1ae87. The downloader verifies SHA-256 hashes before Godot imports them.

Kenney assets are distributed under CC0 1.0. No attribution is required by CC0; this notice is included for transparency and credit.

## Anime pedestrian model

- Miku Nakano model by maya2023: https://sketchfab.com/3d-models/miku-nakano-e5e5194cc9e8437aba4cde008b07c686 — Creative Commons Attribution (CC BY). The project currently contains this one anime GLB; additional distinct character models have not yet been added.

## CC0 anime character models (downloaded at build time)

Source: Broadside 2037 free anime VRM collection, published by Vector Meldrew and Matt Mason. The following character pages identify each model as CC0 1.0, rigged VRM 0.x with 17 face expressions:

- Ximena #5392 — https://broadside2037.com/free-vrchat-avatars/anime-blue-hair-ximena-5392
- Heloise #6272 — https://broadside2037.com/free-vrchat-avatars/anime-blue-hair-heloise-6272
- Yama #6361 — https://broadside2037.com/free-vrchat-avatars/anime-blue-hair-yama-6361
- Maelle #3494 — https://broadside2037.com/free-vrchat-avatars/anime-blue-hair-maelle-3494
- Neve #1833 — https://broadside2037.com/free-vrchat-avatars/anime-blue-hair-neve-1833
- Activity #100 — https://broadside2037.com/free-vrchat-avatars/anime-pink-hair-activity-100
- Perseus #3016 — https://broadside2037.com/free-vrchat-avatars/anime-pink-hair-perseus-3016
- Valery #5361 — https://broadside2037.com/free-vrchat-avatars/anime-pink-hair-valery-5361
- Adagio #243 — https://broadside2037.com/free-vrchat-avatars/anime-pink-hair-adagio-243

The downloader obtains each VRM archive from the corresponding Broadside character ID, extracts the VRM payload, validates the GLB container header, and reports its SHA-256 digest. The game uses these downloaded files as pedestrian models. CC0 1.0 permits reuse without attribution; this list is provided for provenance.
## CC0 anime character models

Four distinct VRoid beta sample characters are bundled at build time from the pinned
`madjin/vrm-samples` mirror. Pixiv's official VRoid FAQ identifies β Ver
AvatarSample_1, _2, _3 and _4 as CC0; the mirror filenames used here are
Darkness_Shibu (the Darkness variant of sample 1), Vivi (sample 2), Vita
(sample 3), and Victoria_Rubin (sample 4).

Official license confirmation:
- https://vroid.pixiv.help/hc/en-us/articles/4402614652569-Do-Vroid-Studio-s-sample-models-come-with-conditions-of-use
- https://vroid.pixiv.help/hc/en-us/articles/360012381793-%CE%B2-Ver-AvatarSample-1
- https://vroid.pixiv.help/hc/en-us/articles/360014900273-%CE%B2-Ver-AvatarSample-2
- https://vroid.pixiv.help/hc/en-us/articles/360014900113-%CE%B2-Ver-AvatarSample-3
- https://vroid.pixiv.help/hc/en-us/articles/360014900233-%CE%B2-Ver-AvatarSample-4

Source mirror: https://github.com/madjin/vrm-samples
Pinned source commit: e16eb187100149a315ad92c3c9968f1d5baa6c7d.
The build verifies each downloaded file against its Git blob SHA before import.
The game spawns one NPC for each distinct model; it does not disguise recolored
copies as separate characters.



## Additional playable male anime character

- Sakurada Fumiriya — official VRoid beta sample model, CC0. Source mirror: https://github.com/madjin/vrm-samples/blob/e16eb187100149a315ad92c3/vroid/beta/Sakurada_Fumiriya.vrm. Official profile and CC0 license: https://vroid.pixiv.help/hc/en-us/articles/360014788554-Sakurada-Fumiriya.
