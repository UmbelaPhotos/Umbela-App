# Contributing to Umbela App

Thanks for helping. Bug reports, docs and code are all welcome.

**Found a security problem?** Do not open an issue: see [SECURITY.md](SECURITY.md).

## Reporting a bug

Open an issue with your phone, the OS version, the app version, the steps to reproduce it and what you expected to happen. Check that logs or screenshots do not show passwords, pairing codes, your `.onion` address or photos you want to keep private.

## Setup

You need what is listed in [Build from source](README.md#build-from-source).

```bash
git clone https://github.com/umbela-photos/umbela-app
cd umbela-app
tool/sync_tor_plugin.sh      # before `flutter pub get`
flutter pub get
flutter run
```

To work on the interface without a server, use demo data: `flutter run --dart-define=USE_MOCK=true`.

How the code is organized is in [ARCHITECTURE.md](ARCHITECTURE.md) (in Spanish).

## Tests

```bash
flutter analyze
flutter test --dart-define=USE_MOCK=true
```

The tests run on every push and pull request. They must not depend on files or paths of your computer: use `Directory.systemTemp`.

## Pull requests

- For something big, open an issue first so we can talk about it.
- Keep each pull request about one thing.
- Format with `dart format`.
- Add a test when you fix a bug or add behavior.
- All network traffic goes through Tor. Be careful with new packages: many make their own requests or cache data in plaintext.
- The `.proto` files are shared with the [server](https://github.com/umbela-photos/umbela-server): a change to the API needs both sides.

By contributing you agree that your work is released under the [AGPL-3.0](LICENSE).
