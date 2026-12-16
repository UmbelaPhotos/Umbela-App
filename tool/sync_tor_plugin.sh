#!/usr/bin/env bash
# Clones the latest Foundation-Devices/tor plugin into third_party/tor and
# turns on Arti's `keymgr` feature, so the app can store the onion client
# authorization key (see lib/core/network/onion_auth.dart).
#
# Run it before `flutter pub get` / `flutter build`. If upstream changes in a
# way that breaks the patch, it fails loudly: fix the patch here.
set -euo pipefail

cd "$(dirname "$0")/.."

REPO="${TOR_PLUGIN_REPO:-https://github.com/Foundation-Devices/tor.git}"
REF="${TOR_PLUGIN_REF:-}"   # empty = default branch (latest)
DEST="third_party/tor"
CARGO="$DEST/rust/Cargo.toml"

rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
if [ -n "$REF" ]; then
  git clone --depth 1 --branch "$REF" "$REPO" "$DEST"
else
  git clone --depth 1 "$REPO" "$DEST"
fi
SHA="$(git -C "$DEST" rev-parse --short HEAD)"
rm -rf "$DEST/.git"   # not a nested repo: just the sources
rm -rf "$DEST/example" "$DEST/test"   # not needed to build the plugin

[ -f "$CARGO" ] || { echo "ERROR: $CARGO not found; upstream layout changed." >&2; exit 1; }

# arti-client = { version = "...", features = ["static", "onion-service-client"] }
#   -> ... "onion-service-client", "keymgr"]
if ! grep -qE '^arti-client = \{[^}]*"onion-service-client"' "$CARGO"; then
  echo "ERROR: arti-client line not found in $CARGO; update tool/sync_tor_plugin.sh." >&2
  exit 1
fi
if ! grep -qE '^arti-client = \{[^}]*"keymgr"' "$CARGO"; then
  sed -i -E '/^arti-client = \{/ s/"onion-service-client"/"onion-service-client", "keymgr"/' "$CARGO"
fi
if ! grep -qE '^arti-client = \{[^}]*"keymgr"' "$CARGO"; then
  echo "ERROR: could not enable keymgr in $CARGO." >&2
  exit 1
fi

tool/patch_tor_bridges.sh "$DEST"
tool/patch_tor_keys.sh "$DEST"
tool/sync_map_plugin.sh

echo "tor plugin @ $SHA ready in $DEST:"
grep -E '^arti-client' "$CARGO"
