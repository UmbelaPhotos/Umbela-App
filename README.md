<div align="center">

<img src="assets/images/logo.png" alt="Umbela logo" width="160" />

# Umbela

**Your own photo library on your phone, served from your own computer, only over Tor.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Tor](https://img.shields.io/badge/Tor-Arti%20embedded-7D4698?logo=torproject&logoColor=white)
![Encryption](https://img.shields.io/badge/AES--256--GCM-Argon2id-success)
![License](https://img.shields.io/badge/license-AGPL--3.0-blue)

</div>

---

Umbela is the app for [Umbela Server](https://github.com/UmbelaPhotos/Umbela-Server), a self-hosted, encrypted photo library. You browse your photos from anywhere without opening a port or trusting a cloud. Tor is built into the app, so there is nothing else to install on the phone.

> **Status:** early development (`0.1.0`), photos only (no video yet). The code has not been audited. Keep another copy of your photos.

## Features

| Feature | Description |
|---|---|
| **Timeline** | Your photos by date, with favorites and a trash you can restore from. |
| **Albums, people and places** | Create albums, name the people found in your photos and see them on a map. |
| **Search** | Search by sentence ("dog on the beach"), filtered by person if you want. The search runs on your server. |
| **Backup** | Uploads the phone's photos to your server, on Wi-Fi only. |
| **AI models** | Choose which of your server's models are used and see their results on each photo. |
| **Several servers** | One profile per server, each with its own keys and Tor bridges. |
| **Encrypted cache** | What you have already seen loads fast and is stored encrypted. |
| **Emergency buttons** | Renew the server's credentials, or destroy its keys, from the phone. |

## How to use it

1. Set up [Umbela Server](https://github.com/UmbelaPhotos/Umbela-Server) on your computer.
2. There, run `umbela-cli pair` and scan the QR code with the app.
3. Run `umbela-cli start`.
4. In the app, type the username and password of your Vault.

The first connection can take a while: Tor has to build its circuits.

**If Tor is blocked** where you are, add plain bridges (`IP:port FINGERPRINT`) from the security sheet. `obfs4`, `snowflake` and `meek` are not supported yet.

## Security

| What | How |
|---|---|
| **Reaching the server** | Only a paired phone can: Tor v3 client authorization. |
| **Traffic** | TLS 1.3 with the hybrid post-quantum `X25519MLKEM768`, inside the onion service. |
| **Server identity** | Before sending your key, the app checks an HMAC made with the secret of the QR over a nonce and the TLS certificate. |
| **Your password** | Never stored. The app derives a key from it (KEK, Argon2id) and sends it only to unlock. |
| **Session** | A 10 minute token, kept in memory. |
| **On the phone** | The KEK and pairing data are in the Android Keystore or iOS Keychain. The cache is encrypted (AES-256-GCM). |
| **Biometrics** | On: the KEK needs your fingerprint or face, and the app locks when you leave it. Off: it opens without asking and never locks. |

**Limits worth knowing**

- A compromised phone, or one stolen unlocked, is not protected.
- Tor reads the client authorization key from a plain file in the app's private storage.
- A photo you share leaves Umbela unencrypted.
- Screenshots are not blocked.

The full model, for the server and the app, is in the server's [security document](https://github.com/UmbelaPhotos/Umbela-Server/blob/main/docs/security.md).

### Emergency buttons

Both are in the security sheet (your profile picture).

| Button | What happens | Your photos |
|---|---|---|
| **Panic: stop server** | The server gets a new `.onion` address and keys, forgets every paired phone and stops. The app erases its cache. To come back, run `pair` and `start` on the server and add it as a new profile. | Kept |
| **Self-destruct server** | Asks for your username and password. The server destroys the keys of your library and stops, and the app removes the profile. | **Lost for good** |

Destroying keys cannot reach backups or copies of the server's folder, and SSDs or snapshots may keep old data.

## Privacy of the map

The map uses [OpenFreeMap](https://openfreemap.org), with no account or API key, and downloads it **through Tor**. OpenFreeMap (and Cloudflare in front of it) sees a Tor exit address and which areas are requested; it does not see your IP, your photos or their coordinates. The markers are drawn on the phone.

Data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors ([ODbL](https://opendatacommons.org/licenses/odbl/)), schema © [OpenMapTiles](https://openmaptiles.org). The attribution shown on the map must stay.

## Build from source

You need [Flutter](https://flutter.dev) (Dart 3.13 or newer), [Rust](https://rustup.rs) with `cargo-ndk`, the Android SDK and NDK, and `git`, `bash` and `python3`.

```bash
cargo install cargo-ndk

git clone https://github.com/UmbelaPhotos/Umbela-App
cd Umbela-App
tool/sync_tor_plugin.sh      # downloads and patches the Tor plugin, before anything else
flutter pub get
flutter run --dart-define=USE_MOCK=false
```

> **Without `--dart-define=USE_MOCK=false` the app runs with demo data** and never connects to a server.

To build the APKs:

```bash
flutter build apk --release --split-per-abi --dart-define=USE_MOCK=false
```

The release build is still signed with the debug key. Set your own signing key in `android/app/build.gradle.kts` before distributing it.

## Development

| Option | Effect |
|---|---|
| `--dart-define=USE_MOCK=false` | Connect to a real server. The default is demo data. |
| `--dart-define=TOR_EXTERNAL=true` | Use a SOCKS5 proxy at `127.0.0.1:9050` instead of the embedded Tor, for example on an emulator. |

```bash
flutter analyze
flutter test
```

The API contract is in `proto/v1` and must be identical to the server's. To regenerate the Dart code (needs `protoc`, `protoc-gen-dart` from the `protoc_plugin` package and `protoc-gen-connect-dart` from the `connectrpc` package):

```bash
protoc -I proto --dart_out=lib/gen --connect-dart_out=lib/gen proto/v1/*.proto
```

The code is organized by feature in `lib/features`, with what they share in `lib/core`. [ARCHITECTURE.md](ARCHITECTURE.md) (in Spanish) explains each folder.

The username and password are turned into the KEK exactly like on the server (`kek_deriver.dart` and `DeriveKEK` in Go), so both must change together:

```text
Argon2id(u32be(len(user)) || user || u32be(len(pass)) || pass, salt)
user: NFKC and case folded · pass: NFKC · t=3, m=64 MiB, p=4, 32 bytes
```

## License

Distributed under the [GNU Affero General Public License v3.0](LICENSE) (AGPL-3.0-only).
