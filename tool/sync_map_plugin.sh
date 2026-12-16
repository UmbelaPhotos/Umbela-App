#!/usr/bin/env bash
# Downloads vector_map_tiles into third_party/vector_map_tiles and applies
# tool/vector_map_tiles.patch, so the app keeps the map tiles encrypted (see
# lib/core/map/tile_storage.dart). sync_tor_plugin.sh runs it.
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION="9.0.0-beta.13"
SHA256="42dce00e0f69352663f4c9c78fe5cc900704f6dd46019640ebda0d84cc14ce68"
DEST="third_party/vector_map_tiles"

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
curl -fsSL -o "$TMP" "https://pub.dev/api/archives/vector_map_tiles-$VERSION.tar.gz"
echo "$SHA256  $TMP" | sha256sum -c - >/dev/null || {
  echo "ERROR: vector_map_tiles $VERSION is not the expected archive." >&2
  exit 1
}

rm -rf "$DEST"
mkdir -p "$DEST"
tar -xzf "$TMP" -C "$DEST" lib pubspec.yaml LICENSE
patch -s -p1 -d "$DEST" < tool/vector_map_tiles.patch

echo "vector_map_tiles $VERSION ready in $DEST"
