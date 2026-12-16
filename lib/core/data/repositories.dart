import '../crypto/vault_crypto.dart';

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
  /// [versions] is only asked for when the vault lacks it.
  Future<bool> upload({
    required Uint8List data,
    required String filename,
    required DateTime takenAt,
    required Future<PhotoVersions> Function() versions,
  });
}

/// What the phone makes of a photo before sending it.
class PhotoVersions {
  const PhotoVersions({
    required this.thumb,
    required this.inter,
    required this.width,
    required this.height,
    this.latitude = 0,
    this.longitude = 0,
  });

  final Uint8List thumb;
  final Uint8List inter;

  /// Size of the original, upright.
  final int width;
  final int height;

  /// 0, 0 when unknown.
  final double latitude;
  final double longitude;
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

/// The AI models and what only they can answer.
abstract class AiRepository {
  Future<List<AiModel>> models();

  /// Turns a bundled model on or off, or sets whether one of the user's runs on
  /// every photo.
  Future<List<AiModel>> setModel(String modelId, {required bool active});

  /// Brings to the phone the files of a model.
  Future<void> downloadModel(String modelId);

  /// Deletes from the phone the file of one of the user's models.
  Future<List<AiModel>> removeModel(String modelId);

  /// Runs on these photos what they are missing, and the user's [modelIds].
  Future<void> analyze(List<String> photoIds, Set<String> modelIds);

  /// Photos that best match the sentence, best first, among those where every
  /// one of [personIds] appears.
  Future<List<Photo>> search(String query, {List<String> personIds = const []});
}

abstract class PlaceRepository {
  Future<List<Place>> list();

  /// The photos taken in some places, newest first.
  Future<List<Photo>> photos(List<String> placeIds);
}

abstract class AuthRepository {
  /// Connects and checks that the server is the one of the pairing QR.
  Future<void> identify(PairingData server);

  /// Signs in with the password's keys, after [identify]. False when the server
  /// does not take them.
  Future<bool> login(PairingData server, VaultKeys keys);

  /// Stops the server process; only starting it again on its machine undoes it.
  Future<void> shutdown(PairingData server);
}
