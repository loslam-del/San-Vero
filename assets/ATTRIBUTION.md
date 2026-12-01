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
