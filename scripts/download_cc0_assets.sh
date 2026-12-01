#!/usr/bin/env bash
set -euo pipefail

# CC0 Kenney models mirrored by Hidencod/tge-assets.
# Upstream commit is pinned so APK builds remain reproducible.
readonly ASSET_REV="e5bd31ec8b339b25d66dd5816a21dd517bd1ae87"
readonly BASE_URL="https://raw.githubusercontent.com/Hidencod/tge-assets/${ASSET_REV}/packs"

fetch_asset() {
  local pack="$1" source="$2" target="$3" expected_blob_sha="$4"
  mkdir -p "$(dirname "$target")"
  echo "Downloading ${pack}/${source} -> ${target}"
  curl --fail --location --silent --show-error \
    --retry 5 --retry-all-errors --connect-timeout 20 --max-time 180 \
    "${BASE_URL}/${pack}/${source}" -o "${target}"
  if [[ ! "$expected_blob_sha" =~ ^[[:xdigit:]]{40}$ ]]; then
    echo "Invalid Git blob SHA configured for ${target}" >&2
    exit 1
  fi
  actual_blob_sha="$(git hash-object "$target")"
  if [[ "$actual_blob_sha" != "$expected_blob_sha" ]]; then
    echo "Git blob SHA mismatch for ${target}: expected ${expected_blob_sha}, got ${actual_blob_sha}" >&2
    rm -f "${target}"
    exit 1
  fi
}

# Commercial and suburban buildings
fetch_asset city-kit-commercial building-a.glb assets/buildings/commercial-a.glb 351d7193acdde07877fc92ce6a7e60de092355c0
fetch_asset city-kit-commercial building-b.glb assets/buildings/commercial-b.glb a71ea2a4ccdca22181b6506a194094cac60f35e2
fetch_asset city-kit-commercial building-c.glb assets/buildings/commercial-c.glb 25296a35058fb056e0c777fe132d3f05c877ebc3
fetch_asset city-kit-commercial building-d.glb assets/buildings/commercial-d.glb a2cc6e10c0b0037b08bb2bf95d849007d07df265
fetch_asset city-kit-suburban building-type-a.glb assets/buildings/suburban-a.glb 4aa2f0d0014f1383fad54acebd53cdf73baa2837
fetch_asset city-kit-suburban building-type-b.glb assets/buildings/suburban-b.glb 2d30737ee91302a856e2a02e9fffe73f102e80c3

# Civilian vehicles
fetch_asset car-kit sedan-sports.glb assets/vehicles/sedan.glb 8561324019d09daf824577187b8bfdb72c6e78f5
fetch_asset car-kit hatchback-sports.glb assets/vehicles/hatchback.glb b60257c4dc57b54d93c37f6f8ee94c8be23569d1
fetch_asset car-kit truck.glb assets/vehicles/truck.glb ab33daad2e0b7d32f4ab1016dc18711988ecc750
fetch_asset car-kit suv-luxury.glb assets/vehicles/suv.glb 804c8660db7a08ee2debece31e4f487567c3d83e
fetch_asset car-kit van.glb assets/vehicles/van.glb 6ab9114050b899242a6147c282b16f6e4e2ea902

# Pedestrian character models
fetch_asset mini-characters character-male-a.glb assets/characters/male-a.glb b752cc09ffe99ec901c8b731a4dc77903a96b4e7
fetch_asset mini-characters character-male-b.glb assets/characters/male-b.glb d007708fdcec68d32668852276a83bf5307f98db
fetch_asset mini-characters character-male-c.glb assets/characters/male-c.glb 8add211babadcf4a72484430850675b2e9704b53
fetch_asset mini-characters character-female-a.glb assets/characters/female-a.glb dc94d308984605963779180b8cb891f5aac04fc4
fetch_asset mini-characters character-female-b.glb assets/characters/female-b.glb 176fabdacad758ec267d7ab8e81f206936a25a38
fetch_asset mini-characters character-female-c.glb assets/characters/female-c.glb 5f34730fa680acc1cb2bd957008c95e71cb91b7c

echo "All CC0 environment, vehicle and character assets downloaded and verified."
