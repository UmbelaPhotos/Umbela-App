import 'dart:async';
import 'dart:io' show Directory;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:path_provider/path_provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart' show Style;

import 'activity.dart';
import 'ai/ai_engine.dart';
import 'ai/model_store.dart';
import 'backup/gallery.dart' show ConnectivityNetworkGate;
import 'crypto/vault_crypto.dart';
import 'data/connect_repositories.dart';
import 'data/library_repositories.dart';
import 'data/mock_repositories.dart';
import 'data/models.dart';
import 'data/repositories.dart';
import 'library/library.dart';
import 'library/library_db.dart';
import 'map/tile_storage.dart';
import 'map/tor_map_style.dart';
import 'network/connect_client.dart';
import 'network/tor_proxy_service.dart';
import 'security/kek_deriver.dart';
import 'security/pairing.dart';
import 'security/profile.dart';
import 'security/security_controller.dart';
import 'storage/secure_storage.dart';
import 'storage/encrypted_cache.dart';

/// `--dart-define=USE_MOCK=true` switches to demo data, with no server.
const useMock = bool.fromEnvironment('USE_MOCK');

/// `--dart-define=TOR_EXTERNAL=true` uses a SOCKS5 proxy at 127.0.0.1:9050
/// instead of the embedded Arti client (emulator development).
const torExternal = bool.fromEnvironment('TOR_EXTERNAL', defaultValue: false);

/// True while the profile is open: the phone accepted the user and has the
/// KEK. The server is not asked; it is caught up with behind the screen.
class UnlockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final unlockedProvider = NotifierProvider<UnlockedNotifier, bool>(
  UnlockedNotifier.new,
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

/// Connects to the Tor network as soon as the app opens, so the unlock does
/// not wait for it. No onion is contacted here.
final torWarmupProvider = Provider<void>((ref) {
  if (useMock) return;
  Future<void> warm() async {
    try {
      final tor = ref.read(torProxyProvider);
      final security = await ref.read(securityProvider.future);
      if (await tor.applyBridges(security.bridgesFor(security.active))) {
        ref.read(connectClientProvider).close();
      }
      if (tor.status == TorStatus.disconnected) await tor.start();
    } catch (_) {
      // The unlock tries again and shows the error.
    }
  }

  unawaited(warm());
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
    // Another profile is another server: reachability starts over. Pairing
    // (no profile before) keeps the connection that just unlocked.
    ref.listen(activeProfileIdProvider, (before, _) {
      if (before != null) state = useMock;
    });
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
  final manager = ConnectClientManager(
    tor: ref.watch(torProxyProvider),
    onReachable: (v) => ref.read(serverReachableProvider.notifier).set(v),
  );
  // Leaving a profile drops its connection; pairing keeps the one that just
  // unlocked.
  ref.listen(activeProfileIdProvider, (before, _) {
    if (before != null) manager.close();
  });
  ref.onDispose(() => manager.close(notify: false));
  return manager;
});

/// Counts the changes to the local library: what shows it loads again.
class LibraryRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final libraryRevisionProvider = NotifierProvider<LibraryRevisionNotifier, int>(
  LibraryRevisionNotifier.new,
);

/// Reaches [server]: Tor with the profile's bridges, this phone's key for the
/// onion, and the check that it is the paired one. [read] is a `ref.read`.
Future<void> reachServer(
  T Function<T>(ProviderListenable<T> provider) read,
  PairingData server, {
  Profile? profile,
  Uint8List? clientAuth,
}) async {
  final tor = read(torProxyProvider);
  final client = read(connectClientProvider);
  if (!useMock && client.isVerified(server)) return;
  final security = await read(securityProvider.future);
  if (await tor.applyBridges(security.bridgesFor(profile)) && !useMock) {
    // The old connection went through the Tor that was just stopped.
    client.close();
  }
  await tor.start();
  if (clientAuth != null) await tor.authorizeOnion(server.onion, clientAuth);
  await read(authRepositoryProvider).identify(server);
}

/// The models, shared by every profile: they hold nothing of the user.
final aiEngineProvider = Provider<AiEngine>((ref) {
  final network = ConnectivityNetworkGate();
  return OnnxAiEngine(
    ModelStore(
      folder: () async =>
          Directory('${(await getApplicationSupportDirectory()).path}/models'),
      mayDownload: () => network.allowed,
      activity: ref.read(activityProvider.notifier),
    ),
  );
});

/// The active profile's library. Null in mock mode and while locked.
final libraryProvider = FutureProvider<Library?>((ref) async {
  if (useMock) return null;
  final id = ref.watch(activeProfileIdProvider);
  if (!ref.watch(unlockedProvider) || id == null) return null;
  final security = ref.read(securityProvider.notifier);
  final profile = ref.read(securityProvider).value!.active!;
  final client = ref.read(connectClientProvider);
  final kek = await security.readKek(id);
  if (kek == null) return null;
  final keys = VaultKeys(kek);
  kek.fillRange(0, kek.length, 0);
  final library = Library(
    db: LibraryDb(
      await security.libraryFile(id),
      await security.libraryKey(id),
    ),
    keys: keys,
    ai: ref.read(aiEngineProvider),
    modelsFolder: Directory(
      '${(await security.libraryFile(id)).parent.path}/models',
    ),
    activity: ref.read(activityProvider.notifier),
    server: () async {
      await reachServer(
        ref.read,
        profile.pairing,
        profile: profile,
        clientAuth: await security.readClientAuth(id),
      );
      if (!client.hasSession &&
          !await ref
              .read(authRepositoryProvider)
              .login(profile.pairing, keys)) {
        // Not the password of this server.
        throw VaultCryptoException();
      }
      return client.sync;
    },
    onChanged: () {
      if (ref.mounted) ref.read(libraryRevisionProvider.notifier).bump();
    },
  );
  // Closed, and its keys wiped, when the profile locks or changes.
  if (ref.mounted) {
    ref.onDispose(library.close);
  } else {
    library.close();
  }
  return library;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => useMock
      ? MockAuthRepository()
      : ConnectAuthRepository(ref.watch(connectClientProvider)),
);

final photoRepositoryProvider = Provider<PhotoRepository>(
  (ref) => useMock
      ? MockPhotoRepository()
      : LibraryPhotoRepository(ref.watch(libraryProvider.future)),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => useMock
      ? MockBackupRepository()
      : LibraryBackupRepository(ref.watch(libraryProvider.future)),
);

final peopleRepositoryProvider = Provider<PeopleRepository>(
  (ref) => useMock
      ? MockPeopleRepository()
      : LibraryPeopleRepository(ref.watch(libraryProvider.future)),
);

final albumRepositoryProvider = Provider<AlbumRepository>(
  (ref) => useMock
      ? MockAlbumRepository()
      : LibraryAlbumRepository(ref.watch(libraryProvider.future)),
);

final placeRepositoryProvider = Provider<PlaceRepository>(
  (ref) => useMock
      ? MockPlaceRepository()
      : LibraryPlaceRepository(ref.watch(libraryProvider.future)),
);

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => useMock
      ? MockAiRepository()
      : LibraryAiRepository(ref.watch(libraryProvider.future)),
);

/// The active profile's encrypted cache of images. Null in mock mode, with no
/// profile, and while the key is out of reach (locked with biometrics): the app
/// then simply goes to the server.
final appCacheProvider = FutureProvider<AppCache?>((ref) async {
  if (useMock) return null;
  final id = ref.watch(activeProfileIdProvider);
  // Locking or unlocking: the key may have gone, or come back.
  ref.watch(unlockedProvider);
  if (id == null) return null;
  final key = await ref.read(securityProvider.notifier).cacheKey(id);
  if (key == null) return null;
  final cache = await AppCache.open(id, key);
  // The database is flushed and closed when the profile locks or changes.
  if (ref.mounted) {
    ref.onDispose(cache.close);
  } else {
    cache.close();
  }
  return cache;
});

Future<AppCache?> _appCache(Ref ref) async {
  try {
    return await ref.read(appCacheProvider.future);
  } catch (_) {
    return null;
  }
}

final tileStorageProvider = Provider<TileStorage>(
  (ref) => TileStorage(() async => (await _appCache(ref))?.tiles),
);

final cacheSizeProvider = FutureProvider.autoDispose<int>(
  (ref) async => await (await _appCache(ref))?.size() ?? 0,
);

final peopleProvider = FutureProvider<List<Person>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(peopleRepositoryProvider).list();
});

final personDetailsProvider = FutureProvider.family<PersonDetails, String>((
  ref,
  id,
) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(peopleRepositoryProvider).details(id);
});

/// The photos in the trash.
final trashProvider = FutureProvider<List<TrashedPhoto>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(photoRepositoryProvider).trash();
});

final albumsProvider = FutureProvider<List<Album>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(albumRepositoryProvider).list();
});

final albumPhotosProvider = FutureProvider.family<List<Photo>, String>((
  ref,
  id,
) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(albumRepositoryProvider).photos(id);
});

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
  (ref, id) async {
    final repo = ref.watch(photoRepositoryProvider);
    final cache = (await _appCache(ref))?.inter;
    final hit = await cache?.read(id);
    if (hit != null) return hit;
    final bytes = await repo.intermediateImage(id);
    if (cache != null && bytes.isNotEmpty) unawaited(cache.write(id, bytes));
    return bytes;
  },
);

/// Originals are big: dropped as soon as the viewer closes.
final photoBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(photoRepositoryProvider).fullImage(id),
);

/// Thumbnails are kept for the app session, and on disk after it: re-fetching
/// them over Tor on every scroll or launch would be slow.
final thumbnailProvider = FutureProvider.family<Uint8List, String>((
  ref,
  id,
) async {
  final repo = ref.watch(photoRepositoryProvider);
  final cache = (await _appCache(ref))?.thumbs;
  final hit = await cache?.read(id);
  if (hit != null) return hit;
  final bytes = await repo.thumbnail(id);
  if (cache != null && bytes.isNotEmpty) unawaited(cache.write(id, bytes));
  return bytes;
});

final placesProvider = FutureProvider<List<Place>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(placeRepositoryProvider).list();
});

/// The photos of some places; [ids] are place ids joined with commas.
final placePhotosProvider = FutureProvider.family<List<Photo>, String>((
  ref,
  ids,
) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(placeRepositoryProvider).photos(ids.split(','));
});

/// Map style and tiles from OpenFreeMap through Tor. Null in mock mode: the
/// Places tab then keeps the drawn grid and never touches the network.
final mapStyleProvider = FutureProvider<Style?>(
  (ref) async => useMock
      ? null
      : await loadTorMapStyle(
          ref.watch(torProxyProvider),
          Directory('${(await getApplicationSupportDirectory()).path}/map'),
        ),
);

final photoDetailsProvider = FutureProvider.family<PhotoDetails, String>((
  ref,
  id,
) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(photoRepositoryProvider).details(id);
});

/// The photos picked in the timeline; empty while not selecting.
class SelectionNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    // Locking or changing profile ends the selection.
    ref.watch(unlockedProvider);
    ref.watch(activeProfileIdProvider);
    return const {};
  }

  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};

  void clear() => state = const {};
}

final selectionProvider = NotifierProvider<SelectionNotifier, Set<String>>(
  SelectionNotifier.new,
);

final aiModelsProvider = FutureProvider<List<AiModel>>((ref) {
  ref.watch(libraryRevisionProvider);
  // Asked again when a download starts or ends.
  ref.watch(activityProvider.select((a) => a[Activity.model]?.ids.join(',')));
  return ref.watch(aiRepositoryProvider).models();
});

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
