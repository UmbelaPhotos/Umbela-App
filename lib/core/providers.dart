import 'dart:async';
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
import 'storage/cache_codecs.dart';
import 'storage/encrypted_cache.dart';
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

/// True while there is a token. Unlike the token, it does not change when the
/// session is renewed, so what depends on it is not rebuilt every 10 minutes.
final unlockedProvider = Provider<bool>(
  (ref) => ref.watch(sessionTokenProvider.select((t) => t != null)),
);

/// When the token stops working; null if the server did not say.
class SessionExpiryNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void set(DateTime? at) => state = at;
}

final sessionExpiryProvider =
    NotifierProvider<SessionExpiryNotifier, DateTime?>(
      SessionExpiryNotifier.new,
    );

/// Counts the times the server refused the token: the cue to unlock again.
class SessionExpiredNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final sessionExpiredProvider = NotifierProvider<SessionExpiredNotifier, int>(
  SessionExpiredNotifier.new,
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
    sessionToken: () => ref.read(sessionTokenProvider),
    // Known from the Unlock reply: no need to ask the server about it.
    sessionExpired: () {
      final at = ref.read(sessionExpiryProvider);
      return at != null && !DateTime.now().isBefore(at);
    },
    onUnauthenticated: () {
      if (ref.read(sessionTokenProvider) == null) return;
      // With the KEK on the phone, unlock again behind the screen; without
      // it the router shows login.
      final renew = ref.read(securityProvider).value?.kekStored == true;
      if (renew) ref.read(pendingUnlockProvider.notifier).set(true);
      ref.read(sessionTokenProvider.notifier).clear();
      if (renew) ref.read(sessionExpiredProvider.notifier).bump();
    },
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

/// The active profile's encrypted cache. Null in mock mode, with no profile,
/// and while the key is out of reach (locked with biometrics): the app then
/// simply goes to the server.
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

final cacheSizeProvider = FutureProvider.autoDispose<int>(
  (ref) async => await (await _appCache(ref))?.size() ?? 0,
);

final timelineCacheProvider = Provider<TimelineCache>(
  (ref) => TimelineCache(() async => (await _appCache(ref))?.timeline),
);

class _Fresh {
  final seen = <String>{};
  final latest = <String, Object?>{};
  final generation = <String, int>{};
}

final _freshProvider = Provider<_Fresh>((ref) {
  ref.watch(activeProfileIdProvider);
  return _Fresh();
});

/// The first time [name] is asked for in a session it is answered from disk at
/// once, and the server is asked behind it: when it answers, the provider
/// builds again with that. Every later ask (a pull to refresh, a change the
/// user made) goes straight to the server.
Future<T> _cachedFirst<T>(
  Ref ref,
  String name,
  Future<T> Function() fetch,
  CacheCodec<T> codec,
) async {
  final fresh = ref.read(_freshProvider);
  final latest = fresh.latest.remove(name);
  if (latest != null) return latest as T;
  final generation = fresh.generation[name] = (fresh.generation[name] ?? 0) + 1;
  final data = (await _appCache(ref))?.data;

  Future<T> load() async {
    final value = await fetch();
    if (data != null) unawaited(data.writeJson(name, codec.encode(value)));
    return value;
  }

  if (data != null && fresh.seen.add(name)) {
    final raw = await data.readJson(name);
    if (raw != null) {
      try {
        final hit = codec.decode(raw);
        unawaited(_refreshLater(ref, fresh, name, generation, load));
        return hit;
      } catch (_) {}
    }
  }
  return load();
}

/// Asks the server until it answers (Tor may still be starting), unless the
/// provider was built again meanwhile.
Future<void> _refreshLater<T>(
  Ref ref,
  _Fresh fresh,
  String name,
  int generation,
  Future<T> Function() load,
) async {
  var wait = const Duration(seconds: 2);
  while (ref.mounted && fresh.generation[name] == generation) {
    if (ref.read(sessionTokenProvider) != null) {
      try {
        final value = await load();
        if (!ref.mounted || fresh.generation[name] != generation) return;
        fresh.latest[name] = value;
        ref.invalidateSelf();
        return;
      } catch (_) {}
    }
    await Future<void>.delayed(wait);
    if (wait < const Duration(seconds: 30)) wait *= 2;
  }
}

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

final peopleProvider = FutureProvider<List<Person>>((ref) {
  final repo = ref.watch(peopleRepositoryProvider);
  return _cachedFirst(ref, 'people', repo.list, listOf(personCodec));
});

final personDetailsProvider = FutureProvider.family<PersonDetails, String>((
  ref,
  id,
) {
  final repo = ref.watch(peopleRepositoryProvider);
  return _cachedFirst(
    ref,
    'person/$id',
    () => repo.details(id),
    personDetailsCodec,
  );
});

/// The photos in the trash. Always asked to the server, never cached.
final trashProvider = FutureProvider<List<TrashedPhoto>>(
  (ref) => ref.watch(photoRepositoryProvider).trash(),
);

final albumsProvider = FutureProvider<List<Album>>((ref) {
  final repo = ref.watch(albumRepositoryProvider);
  return _cachedFirst(ref, 'albums', repo.list, listOf(albumCodec));
});

final albumPhotosProvider = FutureProvider.family<List<Photo>, String>((
  ref,
  id,
) {
  final repo = ref.watch(albumRepositoryProvider);
  return _cachedFirst(
    ref,
    'album/$id/photos',
    () => repo.photos(id),
    listOf(photoCodec),
  );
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
  final repo = ref.watch(placeRepositoryProvider);
  return _cachedFirst(ref, 'places', repo.list, listOf(placeCodec));
});

/// The photos of some places; [ids] are place ids joined with commas.
final placePhotosProvider = FutureProvider.family<List<Photo>, String>((
  ref,
  ids,
) {
  final repo = ref.watch(placeRepositoryProvider);
  return _cachedFirst(
    ref,
    'place/$ids/photos',
    () => repo.photos(ids.split(',')),
    listOf(photoCodec),
  );
});

/// Map style and tiles from OpenFreeMap through Tor. Null in mock mode: the
/// Places tab then keeps the drawn grid and never touches the network.
final mapStyleProvider = FutureProvider<Style?>(
  (ref) => useMock ? null : loadTorMapStyle(ref.watch(torProxyProvider)),
);

final photoDetailsProvider = FutureProvider.family<PhotoDetails, String>((
  ref,
  id,
) {
  final repo = ref.watch(photoRepositoryProvider);
  return _cachedFirst(
    ref,
    'photo/$id',
    () => repo.details(id),
    photoDetailsCodec,
  );
});

final aiModelsProvider = FutureProvider<List<AiModel>>((ref) {
  final repo = ref.watch(aiRepositoryProvider);
  return _cachedFirst(ref, 'models', repo.models, listOf(aiModelCodec));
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
