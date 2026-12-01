#!/usr/bin/env bash
# Teaches the tor plugin to use plain bridges: with the `bridge-client`
# feature on, start_tor reads <state_dir>/bridges.txt (one "IP:port
# [FINGERPRINT]" per line, written by the app) and uses those bridges.
# Without the file nothing changes. Safe to run twice.
set -euo pipefail

cd "$(dirname "$0")/.."
DEST="${1:-third_party/tor}"
CARGO="$DEST/rust/Cargo.toml"
SRC="$DEST/rust/src/api/tor.rs"

[ -f "$CARGO" ] && [ -f "$SRC" ] || { echo "ERROR: $DEST is not the tor plugin." >&2; exit 1; }

if ! grep -qE '^arti-client = \{[^}]*"bridge-client"' "$CARGO"; then
  sed -i -E '/^arti-client = \{/ s/"onion-service-client"/"onion-service-client", "bridge-client"/' "$CARGO"
fi
grep -qE '^arti-client = \{[^}]*"bridge-client"' "$CARGO" \
  || { echo "ERROR: could not enable bridge-client in $CARGO." >&2; exit 1; }

if ! grep -q 'umbela: bridges' "$SRC"; then
  python3 - "$SRC" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
a = "    let mut cfg_builder = TorClientConfig::builder();\n"
b = "    cfg_builder.address_filter().allow_onion_addrs(true);\n"
if s.count(a) != 1 or s.count(b) != 1:
    sys.exit("ERROR: start_tor changed upstream; update tool/patch_tor_bridges.sh.")
s = s.replace(a, "    // umbela: bridges\n    let bridges_file = std::path::Path::new(&state_dir).join(\"bridges.txt\");\n" + a, 1)
s = s.replace(b, b + '''    if let Ok(text) = std::fs::read_to_string(&bridges_file) {
        let mut any = false;
        for line in text
            .lines()
            .map(str::trim)
            .filter(|l| !l.is_empty() && !l.starts_with('#'))
        {
            let bridge = line
                .parse()
                .map_err(|e| TorError::ConfigError(format!("bridge \\"{line}\\": {e}")))?;
            cfg_builder.bridges().bridges().push(bridge);
            any = true;
        }
        if any {
            cfg_builder
                .bridges()
                .enabled(tor_config::BoolOrAuto::Explicit(true));
        }
    }
''', 1)
open(p, "w").write(s)
PY
fi
echo "bridges patch applied to $DEST"
