#!/usr/bin/env bash
# Keeps the onion client authorization keys in RAM: Arti gets an in-memory
# keystore, and the app hands it the keys through two C functions. Safe to
# run twice.
set -euo pipefail

cd "$(dirname "$0")/.."
DEST="${1:-third_party/tor}"
CARGO="$DEST/rust/Cargo.toml"
SRC="$DEST/rust/src/api/tor.rs"

[ -f "$CARGO" ] && [ -f "$SRC" ] || { echo "ERROR: $DEST is not the tor plugin." >&2; exit 1; }

if ! grep -qE '^arti-client = \{[^}]*"ephemeral-keystore"' "$CARGO"; then
  sed -i -E '/^arti-client = \{/ s/"onion-service-client"/"onion-service-client", "ephemeral-keystore", "experimental-api"/' "$CARGO"
fi
grep -qE '^arti-client = \{[^}]*"ephemeral-keystore"' "$CARGO" \
  || { echo "ERROR: could not enable ephemeral-keystore in $CARGO." >&2; exit 1; }

# Same version as arti-client: these are its own crates.
VERSION="$(sed -n -E 's/^arti-client = \{ *version = "([^"]+)".*/\1/p' "$CARGO")"
[ -n "$VERSION" ] || { echo "ERROR: arti-client version not found in $CARGO." >&2; exit 1; }
for crate in tor-hscrypto tor-keymgr tor-llcrypto; do
  grep -qE "^$crate = " "$CARGO" || sed -i "/^arti-client = /a $crate = \"$VERSION\"" "$CARGO"
done

if ! grep -q 'umbela: onion keys' "$SRC"; then
  python3 - "$SRC" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()

def after(anchor, text):
    global s
    if s.count(anchor) != 1:
        sys.exit("ERROR: start_tor changed upstream; update tool/patch_tor_keys.sh.")
    s = s.replace(anchor, anchor + text, 1)

after("    cfg_builder.address_filter().allow_onion_addrs(true);\n", """    // umbela: onion keys
    cfg_builder
        .storage()
        .keystore()
        .primary()
        .kind(tor_config::ExplicitOrAuto::Explicit(
            tor_keymgr::config::ArtiKeystoreKind::Ephemeral,
        ));
""")

after("    let (proxy, proxy_monitor) = monitor_proxy(accept_loop, Some(tasks))?;\n",
      "    *ONION_CLIENT.lock().unwrap() = Some(Arc::downgrade(&client));\n")

s += """
// umbela: onion keys, over the C ABI so no bindings have to be generated.
static ONION_CLIENT: std::sync::Mutex<Option<std::sync::Weak<TorClient<TrackedTorRuntime>>>> =
    std::sync::Mutex::new(None);

unsafe fn onion_client(
    onion: *const std::ffi::c_char,
) -> Option<(Arc<TorClient<TrackedTorRuntime>>, arti_client::HsId)> {
    let id = std::ffi::CStr::from_ptr(onion).to_str().ok()?.parse().ok()?;
    let client = ONION_CLIENT.lock().ok()?.as_ref()?.upgrade()?;
    Some((client, id))
}

/// `onion` is a C string with the `.onion` address, `key` 32 bytes of x25519.
#[no_mangle]
pub unsafe extern "C" fn umbela_add_onion_key(
    onion: *const std::ffi::c_char,
    key: *const u8,
) -> bool {
    let Some((client, id)) = onion_client(onion) else {
        return false;
    };
    let mut bytes = [0u8; 32];
    bytes.copy_from_slice(std::slice::from_raw_parts(key, 32));
    let secret = tor_hscrypto::pk::HsClientDescEncSecretKey::from(
        tor_llcrypto::pk::curve25519::StaticSecret::from(bytes),
    );
    let primary = arti_client::KeystoreSelector::Primary;
    let _ = client.remove_service_discovery_key(primary, id);
    client
        .insert_service_discovery_key(arti_client::KeystoreSelector::Primary, id, secret)
        .is_ok()
}

#[no_mangle]
pub unsafe extern "C" fn umbela_remove_onion_key(onion: *const std::ffi::c_char) -> bool {
    let Some((client, id)) = onion_client(onion) else {
        return false;
    };
    client
        .remove_service_discovery_key(arti_client::KeystoreSelector::Primary, id)
        .is_ok()
}
"""
open(p, "w").write(s)
PY
fi
