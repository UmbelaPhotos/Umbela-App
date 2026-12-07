import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart' show Style;

import 'data/connect_repositories.dart';
import 'data/mock_repositories.dart';
import 'data/models.dart';
import 'data/repositories.dart';
import 'map/tor_map_style.dart';
import 'network/connect_client.dart';
import 'network/tor_proxy_service.dart';
import 'security/kek_deriver.dart';
import 'security/pairing.dart';
import 'security/security_controller.dart';
import 'storage/secure_storage.dart';
import 'storage/timeline_cache.dart';

/// `--dart-define=USE_MOCK=false` switches to the real Connect repositories.
const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: true);

/// `--dart-define=TOR_EXTERNAL=true` uses a SOCKS5 proxy at 127.0.0.1:9050
/// instead of the embedded Arti client (emulator development).
const torExternal = bool.fromEnvironment('TOR_EXTERNAL', defaultValue: false);

/// Session token, RAM only. Null means the vault is locked.
class SessionTokenNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String token) => state = token;
  void clear() => state = null;
}

final sessionTokenProvider = NotifierProvider<SessionTokenNotifier, String?>(
  SessionTokenNotifier.new,
);

final secureStoreProvider = Provider<SecureStore>((_) => SecureStore());

final kekVaultProvider = Provider<KekVault>((_) => FlutterKekVault());

final kekDeriverProvider = Provider<KekDeriver>(
  (_) => const Argon2KekDeriver(),
);

final torProxyProvider = Provider<TorProxyService>((ref) {
  return (useMock || torExternal)
      ? ExternalSocksProxyService()
      : ArtiTorProxyService();
});

final torStatusProvider = StreamProvider<TorStatus>((ref) async* {
  final tor = ref.watch(torProxyProvider);
  yield tor.status;
  yield* tor.statusStream;
});

/// True once the server has answered a request through Tor. Tor being
/// "connected" is not enough: the onion circuit and first reply come after.
class ServerReachableNotifier extends Notifier<bool> {
  @override
  bool build() {
    // Another profile is another server: reachability starts over.
    ref.watch(activeProfileIdProvider);
    return useMock;
  }

  void set(bool value) => state = value;
}

final serverReachableProvider = NotifierProvider<ServerReachableNotifier, bool>(
  ServerReachableNotifier.new,
);

/// The profile in use. Everything tied to a server (connection, cached
/// timeline, loaded lists) watches this and starts over when it changes.
final activeProfileIdProvider = Provider<String?>(
  (ref) => ref.watch(securityProvider.select((s) => s.value?.activeId)),
);

/// A server whose QR was scanned but that has no profile yet: the profile is
/// created only once the server accepts the login.
class PendingPairingNotifier extends Notifier<PairingData?> {
  @override
  PairingData? build() => null;

  void set(PairingData? pairing) => state = pairing;
}

final pendingPairingProvider =
    NotifierProvider<PendingPairingNotifier, PairingData?>(
      PendingPairingNotifier.new,
    );

/// Set when the user asked to switch profile, so the landing page waits for
/// a choice instead of unlocking the profile they just left.
class HoldUnlockNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final holdUnlockProvider = NotifierProvider<HoldUnlockNotifier, bool>(
  HoldUnlockNotifier.new,
);

final connectClientProvider = Provider<ConnectClientManager>((ref) {
  ref.watch(activeProfileIdProvider);
  final manager = ConnectClientManager(
    tor: ref.watch(torProxyProvider),
    sessionToken: () => ref.read(sessionTokenProvider),
    // The server wants a new Unlock: drop the token, the router shows login.
    onUnauthenticated: () => ref.read(sessionTokenProvider.notifier).clear(),
    onReachable: (v) => ref.read(serverReachableProvider.notifier).set(v),
  );
  ref.onDispose(() => manager.close(notify: false));
  return manager;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => useMock
      ? MockAuthRepository()
      : ConnectAuthRepository(ref.watch(connectClientProvider)),
);

final photoRepositoryProvider = Provider<PhotoRepository>(
  (ref) => useMock
      ? MockPhotoRepository()
      : ConnectPhotoRepository(ref.watch(connectClientProvider)),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => useMock
      ? MockBackupRepository()
      : ConnectBackupRepository(ref.watch(connectClientProvider)),
);

final peopleRepositoryProvider = Provider<PeopleRepository>(
  (ref) => useMock
      ? MockPeopleRepository()
      : ConnectPeopleRepository(ref.watch(connectClientProvider)),
);

final albumRepositoryProvider = Provider<AlbumRepository>(
  (ref) => useMock
      ? MockAlbumRepository()
      : ConnectAlbumRepository(ref.watch(connectClientProvider)),
);

final placeRepositoryProvider = Provider<PlaceRepository>(
  (ref) => useMock
      ? MockPlaceRepository()
      : ConnectPlaceRepository(ref.watch(connectClientProvider)),
);

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => useMock
      ? MockAiRepository()
      : ConnectAiRepository(ref.watch(connectClientProvider)),
);

final timelineCacheProvider = Provider<TimelineCache>(
  (ref) => TimelineCache(profileId: ref.watch(activeProfileIdProvider)),
);

/// True between "the phone accepted the user" (biometrics, or nothing when
/// they are off) and "the server accepted the KEK". The app is already usable
/// in that window, on cached data, while Tor starts in the background.
class PendingUnlockNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final pendingUnlockProvider = NotifierProvider<PendingUnlockNotifier, bool>(
  PendingUnlockNotifier.new,
);

final peopleProvider = FutureProvider<List<Person>>(
  (ref) => ref.watch(peopleRepositoryProvider).list(),
);

final personDetailsProvider = FutureProvider.family<PersonDetails, String>(
  (ref, id) => ref.watch(peopleRepositoryProvider).details(id),
);

final albumsProvider = FutureProvider<List<Album>>(
  (ref) => ref.watch(albumRepositoryProvider).list(),
);

final albumPhotosProvider = FutureProvider.family<List<Photo>, String>(
  (ref, id) => ref.watch(albumRepositoryProvider).photos(id),
);

/// Covers the user just picked, shown at once while the server confirms.
/// Keys are `person:<id>` and `album:<id>`; the value is the photo id.
class CoverOverridesNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  void set(String key, String photoId) => state = {...state, key: photoId};

  void remove(String key) => state = {...state}..remove(key);
}

final coverOverridesProvider =
    NotifierProvider<CoverOverridesNotifier, Map<String, String>>(
      CoverOverridesNotifier.new,
    );

/// The 1080 px version shown while the original downloads.
final photoInterProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(photoRepositoryProvider).intermediateImage(id),
);

/// Originals are big: dropped as soon as the viewer closes.
final photoBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(photoRepositoryProvider).fullImage(id),
);

/// Thumbnails are cached for the app session: re-fetching them over Tor on
/// every scroll would be slow.
final thumbnailProvider = FutureProvider.family<Uint8List, String>(
  (ref, id) => ref.watch(photoRepositoryProvider).thumbnail(id),
);

final placesProvider = FutureProvider<List<Place>>(
  (ref) => ref.watch(placeRepositoryProvider).list(),
);

/// The photos of some places; [ids] are place ids joined with commas.
final placePhotosProvider = FutureProvider.family<List<Photo>, String>(
  (ref, ids) => ref.watch(placeRepositoryProvider).photos(ids.split(',')),
);

/// Map style and tiles from OpenFreeMap through Tor. Null in mock mode: the
/// Places tab then keeps the drawn grid and never touches the network.
final mapStyleProvider = FutureProvider<Style?>(
  (ref) => useMock ? null : loadTorMapStyle(ref.watch(torProxyProvider)),
);

final photoDetailsProvider = FutureProvider.family<PhotoDetails, String>(
  (ref, id) => ref.watch(photoRepositoryProvider).details(id),
);

final aiModelsProvider = FutureProvider<List<AiModel>>(
  (ref) => ref.watch(aiRepositoryProvider).models(),
);

/// Search by what the photos show. [people] are person ids joined with commas.
final photoSearchProvider = FutureProvider.autoDispose
    .family<List<Photo>, ({String query, String people})>(
      (ref, search) => ref
          .watch(aiRepositoryProvider)
          .search(
            search.query,
            personIds: search.people.isEmpty ? [] : search.people.split(','),
          ),
    );
