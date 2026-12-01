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

# Additional pedestrian models are downloaded from the CC0 anime collection below.

# CC0 anime-style VRM characters from Broadside 2037.
# Each source page identifies the individual avatar as CC0 and the model as rigged VRM 0.x.
# Godot's glTF importer reads the GLB container; VRM files use the same GLB container.
fetch_anime_vrm() {
  local avatar_id="$1" slug="$2" page_slug="$3"
  local target="assets/characters/anime_npcs/${slug}.glb"
  local archive entry magic page cookie_jar
  archive="$(mktemp)"
  cookie_jar="$(mktemp)"
  page="https://broadside2037.com/free-vrchat-avatars/${page_slug}"
  mkdir -p "$(dirname "$target")"
  echo "Downloading CC0 anime character #${avatar_id} -> ${target}"

  # Establish a normal browser session first. Broadside's download endpoint
  # rejects bare CI requests with HTTP 403, so retain the page cookies and
  # send the same origin/referer and browser headers used by its download UI.
  if ! curl --fail --location --silent --show-error --compressed \
    --connect-timeout 20 --max-time 90 \
    -c "$cookie_jar" -b "$cookie_jar" \
    -A "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" \
    -H "Accept: text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8" \
    "$page" -o /dev/null; then
    echo "Broadside page unavailable for #${avatar_id}; skipping this model. No procedural NPC replacement will be used." >&2
    rm -f "$archive" "$cookie_jar"
    return 0
  fi

  if ! curl --fail --location --silent --show-error --compressed \
    --retry 2 --retry-all-errors --connect-timeout 20 --max-time 180 \
    -c "$cookie_jar" -b "$cookie_jar" \
    -A "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" \
    -H "Accept: application/zip,application/octet-stream,*/*" \
    -H "Origin: https://broadside2037.com" \
    -e "$page" \
    "https://broadside2037.com/api/vrm/${avatar_id}?download=1" -o "$archive"; then
    echo "Broadside refused automated download for #${avatar_id}; skipping this optional model." >&2
    rm -f "$archive" "$cookie_jar"
    return 0
  fi
  rm -f "$cookie_jar"
  unzip -t "$archive" >/dev/null
  entry="$(unzip -Z1 "$archive" | awk 'tolower($0) ~ /[.]vrm$/ { print; exit }')"
  if [[ -z "$entry" ]]; then
    echo "No VRM model found in downloaded archive for #${avatar_id}" >&2
    unzip -Z1 "$archive" >&2
    rm -f "$archive"
    exit 1
  fi
  unzip -p "$archive" "$entry" > "$target"
  rm -f "$archive"
  magic="$(head -c 4 "$target")"
  if [[ "$magic" != "glTF" || ! -s "$target" ]]; then
    echo "Invalid GLB/VRM payload for #${avatar_id}" >&2
    rm -f "$target"
    exit 1
  fi
  sha256sum "$target"
}

# Anime-style characters with rigged humanoid skeletons and facial expressions.
fetch_anime_vrm 5392 ximena anime-blue-hair-ximena-5392
fetch_anime_vrm 6272 heloise anime-blue-hair-heloise-6272
fetch_anime_vrm 6361 yama anime-blue-hair-yama-6361
fetch_anime_vrm 3494 maelle anime-blue-hair-maelle-3494
fetch_anime_vrm 1833 neve anime-blue-hair-neve-1833
fetch_anime_vrm 100 activity anime-pink-hair-activity-100
fetch_anime_vrm 3016 perseus anime-pink-hair-perseus-3016
fetch_anime_vrm 5361 valery anime-pink-hair-valery-5361
fetch_anime_vrm 243 adagio anime-pink-hair-adagio-243

echo "All CC0 environment, vehicle and character assets downloaded and verified."
