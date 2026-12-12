import 'dart:typed_data';

import '../security/pairing.dart';
import 'models.dart';

class TimelinePage {
  const TimelinePage(this.photos, [this.nextCursor = '']);
  final List<Photo> photos;

  /// Empty on the last page.
  final String nextCursor;
}

abstract class PhotoRepository {
  /// Photo count per month, newest first. A few KB for the whole library.
  Future<List<TimelineBucket>> timelineBuckets();

  /// One page of photos taken in [from]..[to] (open when null), newest first.
  /// Pass the previous page's `nextCursor` to continue; empty means the start.
  Future<TimelinePage> timelinePage({
    DateTime? from,
    DateTime? to,
    String cursor = '',
    int pageSize = 500,
  });
  Future<PhotoDetails> details(String photoId);
  Future<Uint8List> thumbnail(String photoId);
  Future<Uint8List> intermediateImage(String photoId);
  Future<Uint8List> fullImage(String photoId);

  /// Flips the favorite flag and returns the new value.
  Future<bool> toggleFavorite(String photoId);

  /// Sends the photo to the trash; it can be restored from there.
  Future<void> delete(String photoId);

  /// The photos in the trash, the most recently deleted first.
  Future<List<TrashedPhoto>> trash();
  Future<void> restore(String photoId);

  /// Erases a photo that is in the trash for good.
  Future<void> deletePermanently(String photoId);
  Future<void> emptyTrash();
  Future<void> addToAlbum(String photoId, String albumId);
}

/// Phone backup: send the vault the photos it lacks.
abstract class BackupRepository {
  /// The subset of [hashes] (hex SHA-256 of the files) the vault lacks.
  Future<List<String>> missing(List<String> hashes);

  /// Uploads one photo. Returns false when the vault already had it.
  Future<bool> upload({
    required Uint8List data,
    required String filename,
    required DateTime takenAt,
  });
}

abstract class PeopleRepository {
  Future<List<Person>> list();
  Future<Person> label(String personId, String name);
  Future<PersonDetails> details(String personId);

  /// Makes [photoId] the person's picture.
  Future<Person> setCover(String personId, String photoId);
}

abstract class AlbumRepository {
  Future<List<Album>> list();
  Future<Album> create(String name);
  Future<List<Photo>> photos(String albumId);

  /// Makes [photoId] the album's picture.
  Future<Album> setCover(String albumId, String photoId);
}

/// The AI models of the server and what only they can answer.
abstract class AiRepository {
  Future<List<AiModel>> models();

  /// Selects the model [modelId] of a single type (empty for the bundled one),
  /// or turns a detection or classification model on or off.
  Future<List<AiModel>> setModel(
    AiModelType type,
    String modelId, {
    bool active = true,
  });

  /// Photos that best match the sentence, best first, among those where every
  /// one of [personIds] appears.
  Future<List<Photo>> search(String query, {List<String> personIds = const []});
}

abstract class PlaceRepository {
  Future<List<Place>> list();

  /// The photos taken in some places, newest first.
  Future<List<Photo>> photos(List<String> placeIds);
}

class VaultStatus {
  const VaultStatus({required this.isUnlocked, required this.expiresAt});
  final bool isUnlocked;
  final DateTime? expiresAt;
}

class UnlockResult {
  const UnlockResult(this.sessionToken, {this.expiresAt});
  final String sessionToken;
  final DateTime? expiresAt;
}

abstract class AuthRepository {
  /// Sends the KEK once and returns the RAM-only session token that replaces
  /// it on every later call.
  Future<UnlockResult> unlock({
    required PairingData server,
    required Uint8List kek,
  });

  Future<VaultStatus> status();

  /// Locks the vault right away; the server drops the session token and KEK.
  Future<void> lock();

  /// Stops the server process; only starting it again on its machine undoes it.
  Future<void> shutdown();

  /// Destroys the keys of the vault on the server: its photos are lost for good.
  Future<void> selfDestruct(Uint8List kek);
}
