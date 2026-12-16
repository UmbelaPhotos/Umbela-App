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

Umbela is the app for [Umbela Server](https://github.com/umbela-photos/umbela-server), a self-hosted, end-to-end encrypted photo library: the phone encrypts and decrypts, and the server only stores what it cannot open. You browse your photos from anywhere without opening a port or trusting a cloud. Tor is built into the app, so there is nothing else to install on the phone.

> **Status:** early development (`0.1.0`), photos only (no video yet). Keep another copy of your photos.

## Features

| Feature | Description |
|---|---|
| **Timeline** | Your photos by date, with favorites and a trash you can restore from. |
| **Albums and places** | Create albums and see your photos on a map. |
| **Selection** | Long-press a photo to share, favorite or analyze several at once. |
| **Search** | Find albums, places and dates. It runs on the phone. |
| **Backup** | Encrypts the phone's photos and uploads them to your server, on Wi-Fi only. |
| **Several servers** | One profile per server, each with its own keys and Tor bridges. |
| **Local library** | The list of your photos is kept encrypted on the phone, so the timeline opens at once. What you have already seen is cached too. |
| **Panic button** | Renew the server's credentials from the phone. |

**People and search by sentence** run on the phone: CLIP ViT-B/32 (with its multilingual text model), YuNet and AdaFace. The phone downloads them from your server over Tor, only on Wi-Fi, checks their SHA-256 and keeps them. It analyzes what it uploads and whatever is still missing, once every model it needs is on the phone; **AI models** shows which are downloaded, downloading or missing. In **AI models** you can turn any of them off, which also deletes it from the phone.

**Your own detection and classification models** are added on the computer with `umbela-cli add-ai-model`. Tick *Run on all photos*, or long-press photos, select them and tap *Analyze*.

## How to use it

1. Set up [Umbela Server](https://github.com/umbela-photos/umbela-server) on your computer.
2. There, run `umbela-cli pair` and scan the QR code with the app.
3. Run `umbela-cli start` (or `umbela-cli startup` to have it start every time you log in; if you use it, don't run `start` too).
4. In the app, type the username and password of your Vault.

The first connection can take a while: Tor has to build its circuits.

**If Tor is blocked** where you are, add plain bridges (`IP:port FINGERPRINT`) from the security sheet. `obfs4`, `snowflake` and `meek` are not supported yet.

## Security

| What | How |
|---|---|
| **Reaching the server** | Only a paired phone can: Tor v3 client authorization. |
| **Traffic** | TLS 1.3 with the hybrid post-quantum `X25519MLKEM768`, inside the onion service. |
| **Your library** | Photos, thumbnails and their data are encrypted and decrypted on the phone (AES-256-GCM). |
| **Server identity** | Before asking for anything else, the app checks an HMAC made with the secret of the QR over a nonce and the TLS certificate. |
| **Your password** | Never stored or sent. The app derives the key of your library from it (KEK, Argon2id). |
| **Login** | The server asks the app to sign a random number with a key made from the KEK, and hands out a 10 minute token. Without it nothing can be read, written or deleted. |
| **On the phone** | The KEK, the client authorization key and the pairing data are in the Android Keystore or iOS Keychain. The copy of your library and the image cache are in SQLCipher databases. |
| **Biometrics** | On: the KEK and the client authorization key need your fingerprint, face or screen lock, and the app locks when you leave it. Off: it opens without asking and never locks. |

**Limits worth knowing**

- A compromised phone, or one stolen unlocked, is only partly protected: with biometrics on the app locks when you leave it, and `umbela-cli remove-phone` cuts it off from the server, but whoever gets in while it is open, or has malware on it, can see your photos.
- Whoever has the Tor key of a paired phone can try passwords against your server. Use a strong one and keep the pairing QR secret.
- Changing the password and exporting are only possible from the server, with `umbela-cli change-password` and `umbela-cli takeout`.
- A photo you share leaves Umbela unencrypted.
- Screenshots are not blocked.

The full model, for the server and the app, is in the server's [security document](https://github.com/umbela-photos/umbela-server/blob/main/docs/security.md).

### Panic button

It is in the security sheet (your profile picture).

| Button | What happens | Your photos |
|---|---|---|
| **Panic: stop server** | The server gets a new `.onion` address and keys, forgets every paired phone and stops. The app erases its library and cache. To come back, run `pair` and `start` on the server and add it as a new profile. | Kept |

## Privacy of the map

The map uses [OpenFreeMap](https://openfreemap.org), with no account or API key, and downloads it **through Tor**. OpenFreeMap (and Cloudflare in front of it) sees a Tor exit address and which areas are requested; it does not see your IP, your photos or their coordinates. The markers are drawn on the phone.

Data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors ([ODbL](https://opendatacommons.org/licenses/odbl/)), schema © [OpenMapTiles](https://openmaptiles.org). The attribution shown on the map must stay.

## Build from source

You need [Flutter](https://flutter.dev) (Dart 3.13 or newer), [Rust](https://rustup.rs) with `cargo-ndk`, the Android SDK and NDK, and `git`, `bash` and `python3`.

```bash
cargo install cargo-ndk

git clone https://github.com/umbela-photos/umbela-app
cd umbela-app
tool/sync_tor_plugin.sh      # downloads and patches the Tor plugin and the map library, before anything else
flutter pub get
flutter run
```

> To try the app with demo data, without a server, add `--dart-define=USE_MOCK=true`.

To build the APKs:

```bash
flutter build apk --release --split-per-abi
```

The release build is signed with the debug key unless `ANDROID_KEYSTORE_PATH` and `ANDROID_KEYSTORE_PASSWORD` are set (key alias `umbela`). Use your own key before distributing it.

Pushing a tag such as `v0.1.0` builds the APKs and an unsigned IPA for iPhone and publishes them in the releases ([release.yml](.github/workflows/release.yml)).

## Development

| Option | Effect |
|---|---|
| `--dart-define=USE_MOCK=true` | Use demo data instead of a real server. The tests need it. |
| `--dart-define=TOR_EXTERNAL=true` | Use a SOCKS5 proxy at `127.0.0.1:9050` instead of the embedded Tor, for example on an emulator. |

```bash
flutter analyze
flutter test --dart-define=USE_MOCK=true
```

The API contract is in `proto/v1` and must be identical to the server's. To regenerate the Dart code (needs `protoc`, `protoc-gen-dart` from the `protoc_plugin` package and `protoc-gen-connect-dart` from the `connectrpc` package):

```bash
protoc -I proto --dart_out=lib/gen --connect-dart_out=lib/gen proto/v1/*.proto
```

The code is organized by feature in `lib/features`, with what they share in `lib/core`. [ARCHITECTURE.md](ARCHITECTURE.md) (in Spanish) explains each folder.

The username and password are turned into the KEK exactly like on the server (`kek_deriver.dart` and `DeriveKEK` in Go), so both must change together. The same goes for the encrypted format (`vault_crypto.dart` and `internal/crypto` in Go):

```text
Argon2id(u32be(len(user)) || user || u32be(len(pass)) || pass, salt)
user: NFKC and case folded · pass: NFKC · t=3, m=64 MiB, p=4, 32 bytes
```

## License

Distributed under the [GNU Affero General Public License v3.0](LICENSE) (AGPL-3.0-only).

The search models the app downloads from your server keep their own licenses: CLIP ViT-B/32 by OpenAI (MIT) and its multilingual text half by sentence-transformers (Apache 2.0). Their texts are in the server's [packaging/licenses](https://github.com/umbela-photos/umbela-server/tree/main/packaging/licenses) and are installed with the models.
