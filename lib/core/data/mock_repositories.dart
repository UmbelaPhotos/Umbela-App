import 'dart:typed_data';

import '../security/pairing.dart';
import '../crypto/vault_crypto.dart';
import 'models.dart';
import 'repositories.dart';

const _latency = Duration(milliseconds: 250);

class MockData {
  MockData._();

  static const people = [
    Person(id: 'p1', name: 'Mom', photoCount: 248, albumCount: 6, seed: 0),
    Person(id: 'p2', name: 'Carlos', photoCount: 132, albumCount: 4, seed: 1),
    Person(id: 'p3', name: 'Sofía', photoCount: 97, albumCount: 3, seed: 2),
    Person(id: 'p4', name: '', photoCount: 14, albumCount: 1, seed: 3),
  ];

  static const albums = [
    Album(id: 'a1', name: 'Family 2026', photoCount: 312),
    Album(id: 'a2', name: 'Vacation', photoCount: 184),
    Album(id: 'a3', name: 'Sofía’s birthday', photoCount: 76, videoCover: true),
    Album(id: 'a4', name: 'Pets', photoCount: 58),
  ];

  static const places = [
    Place(id: 'l1', name: 'León de los Aldama, Gto.', photoCount: 428),
    Place(id: 'l2', name: 'Mexico City', photoCount: 156),
    Place(id: 'l3', name: 'Guanajuato Centro', photoCount: 63),
  ];

  static List<Photo> photos({int count = 22}) {
    final now = DateTime.now();
    return List.generate(count, (i) {
      final DateTime t;
      if (i < 5) {
        t = now;
      } else if (i < 10) {
        t = now.subtract(const Duration(days: 1));
      } else if (i < 16) {
        t = DateTime(now.year, now.month, 2 + (i % 3));
      } else {
        t = DateTime(now.year, now.month - 1, 20 - i % 5);
      }
      return Photo(
        id: 'ph$i',
        takenAt: t,
        isVideo: i % 7 == 2,
        tall: i % 5 == 0,
      );
    });
  }
}

class MockAuthRepository implements AuthRepository {
  @override
  Future<void> identify(PairingData server) => Future<void>.delayed(_latency);

  @override
  Future<bool> login(PairingData server, VaultKeys keys) async => true;

  @override
  Future<void> shutdown(PairingData server) async {}
}

class MockPhotoRepository implements PhotoRepository {
  @override
  Future<List<TimelineBucket>> timelineBuckets() async {
    await Future<void>.delayed(_latency);
    final counts = <int, int>{};
    for (final p in MockData.photos()) {
      final key = p.takenAt.year * 12 + p.takenAt.month - 1;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final keys = counts.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final k in keys)
        TimelineBucket(
          year: k ~/ 12,
          month: k % 12 + 1,
          count: counts[k]!,
          from: DateTime(k ~/ 12, k % 12 + 1),
          to: DateTime(
            k ~/ 12,
            k % 12 + 2,
          ).subtract(const Duration(seconds: 1)),
        ),
    ];
  }

  @override
  Future<TimelinePage> timelinePage({
    DateTime? from,
    DateTime? to,
    String cursor = '',
    int pageSize = 500,
  }) async {
    await Future<void>.delayed(_latency);
    // The demo fits in one page.
    final photos = MockData.photos()
        .where(
          (p) =>
              (from == null || !p.takenAt.isBefore(from)) &&
              (to == null || !p.takenAt.isAfter(to)),
        )
        .toList();
    return TimelinePage(photos);
  }

  @override
  Future<PhotoDetails> details(String photoId) async {
    await Future<void>.delayed(_latency);
    final photo = MockData.photos().firstWhere(
      (p) => p.id == photoId,
      orElse: () => MockData.photos().first,
    );
    return PhotoDetails(
      photo: Photo(id: photo.id, takenAt: DateTime(2026, 9, 14, 18, 42)),
      uploader: 'Valentina',
      placeName: 'León, Gto.',
      iso: 100,
      aperture: 1.8,
      encryptedAtRest: true,
      latitude: 21.1236,
      longitude: -101.6860,
      width: 4032,
      height: 3024,
      title: 'IMG_2043.jpg',
      description: 'Birthday in the garden',
      addedAt: DateTime(2026, 9, 15, 9, 10),
      faces: const [
        FaceInPhoto(personId: 'p1', name: 'Mom', confidence: 0.98, seed: 0),
        FaceInPhoto(personId: 'p2', name: 'Carlos', confidence: 0.94, seed: 1),
        FaceInPhoto(personId: 'p3', name: 'Sofía', confidence: 0.89, seed: 2),
      ],
    );
  }

  @override
  Future<Uint8List> thumbnail(String photoId) async => Uint8List(0);

  @override
  Future<Uint8List> intermediateImage(String photoId) async => Uint8List(0);

  @override
  Future<Uint8List> fullImage(String photoId) async => Uint8List(0);

  final _favorites = <String>{};

  @override
  Future<bool> toggleFavorite(String photoId) async {
    await Future<void>.delayed(_latency);
    return _favorites.add(photoId) || !_favorites.remove(photoId);
  }

  final _trash = <TrashedPhoto>[];

  @override
  Future<void> delete(String photoId) async {
    await Future<void>.delayed(_latency);
    final photo = MockData.photos().where((p) => p.id == photoId).firstOrNull;
    if (photo != null) _trash.insert(0, TrashedPhoto(photo, DateTime.now()));
  }

  @override
  Future<List<TrashedPhoto>> trash() async {
    await Future<void>.delayed(_latency);
    return List.of(_trash);
  }

  @override
  Future<void> restore(String photoId) async {
    await Future<void>.delayed(_latency);
    _trash.removeWhere((t) => t.photo.id == photoId);
  }

  @override
  Future<void> deletePermanently(String photoId) async {
    await Future<void>.delayed(_latency);
    _trash.removeWhere((t) => t.photo.id == photoId);
  }

  @override
  Future<void> emptyTrash() async {
    await Future<void>.delayed(_latency);
    _trash.clear();
  }

  @override
  Future<void> addToAlbum(String photoId, String albumId) async {
    await Future<void>.delayed(_latency);
  }
}

class MockPeopleRepository implements PeopleRepository {
  final _people = [...MockData.people];

  @override
  Future<List<Person>> list() async {
    await Future<void>.delayed(_latency);
    return List.of(_people);
  }

  @override
  Future<Person> label(String personId, String name) async {
    final i = _people.indexWhere((p) => p.id == personId);
    final old = _people[i];
    final updated = Person(
      id: old.id,
      name: name,
      photoCount: old.photoCount,
      albumCount: old.albumCount,
      seed: old.seed,
    );
    _people[i] = updated;
    return updated;
  }

  @override
  Future<PersonDetails> details(String personId) async {
    await Future<void>.delayed(_latency);
    final person = _people.firstWhere((p) => p.id == personId);
    return PersonDetails(
      person: person,
      albums: MockData.albums.take(3).toList(),
      places: MockData.places.take(2).toList(),
      photos: MockData.photos(count: 14),
    );
  }

  @override
  Future<Person> setCover(String personId, String photoId) async {
    final i = _people.indexWhere((p) => p.id == personId);
    final old = _people[i];
    return _people[i] = Person(
      id: old.id,
      name: old.name,
      photoCount: old.photoCount,
      albumCount: old.albumCount,
      seed: old.seed,
      coverPhotoId: photoId,
    );
  }
}

class MockAlbumRepository implements AlbumRepository {
  final _albums = [...MockData.albums];

  @override
  Future<List<Album>> list() async {
    await Future<void>.delayed(_latency);
    return List.of(_albums);
  }

  @override
  Future<Album> create(String name) async {
    final album = Album(
      id: 'a${_albums.length + 1}',
      name: name,
      photoCount: 0,
    );
    _albums.add(album);
    return album;
  }

  @override
  Future<List<Photo>> photos(String albumId) async {
    await Future<void>.delayed(_latency);
    final album = _albums.firstWhere((a) => a.id == albumId);
    return MockData.photos(count: 8 + album.photoCount % 14);
  }

  @override
  Future<Album> setCover(String albumId, String photoId) async {
    final i = _albums.indexWhere((a) => a.id == albumId);
    final old = _albums[i];
    return _albums[i] = Album(
      id: old.id,
      name: old.name,
      photoCount: old.photoCount,
      encrypted: old.encrypted,
      videoCover: old.videoCover,
      coverPhotoId: photoId,
    );
  }
}

class MockAiRepository implements AiRepository {
  var _models = const [
    AiModel(
      id: 'faceDetection',
      name: 'YuNet',
      type: AiModelType.faceDetection,
      active: true,
      downloaded: true,
    ),
    AiModel(
      id: 'faceRecognition',
      name: 'AdaFace IR-18',
      type: AiModelType.faceEmbedding,
      active: true,
      downloaded: true,
    ),
    AiModel(
      id: 'imageSearch',
      name: 'CLIP ViT-B/32',
      type: AiModelType.imageSearch,
      active: true,
      downloaded: true,
    ),
    AiModel(
      id: 'textSearch',
      name: 'CLIP multilingual',
      type: AiModelType.textSearch,
      active: true,
      downloaded: true,
    ),
    AiModel(id: 'm2', name: 'yolo11n', type: AiModelType.detection),
    AiModel(id: 'm3', name: 'yolo11n-cls', type: AiModelType.classification),
  ];

  @override
  Future<List<AiModel>> models() async {
    await Future<void>.delayed(_latency);
    return _models;
  }

  List<AiModel> _change(String id, {bool? active, bool? downloaded}) =>
      _models = [
        for (final m in _models)
          AiModel(
            id: m.id,
            name: m.name,
            type: m.type,
            active: m.id == id ? active ?? m.active : m.active,
            downloaded: m.id == id ? downloaded ?? m.downloaded : m.downloaded,
          ),
      ];

  @override
  Future<List<AiModel>> setModel(String modelId, {required bool active}) async {
    await Future<void>.delayed(_latency);
    return _change(modelId, active: active);
  }

  @override
  Future<void> downloadModel(String modelId) async {
    await Future<void>.delayed(_latency);
    _change(modelId, downloaded: true);
  }

  @override
  Future<List<AiModel>> removeModel(String modelId) async {
    await Future<void>.delayed(_latency);
    return _change(modelId, active: false, downloaded: false);
  }

  @override
  Future<void> analyze(List<String> photoIds, Set<String> modelIds) =>
      Future<void>.delayed(_latency);

  @override
  Future<List<Photo>> search(
    String query, {
    List<String> personIds = const [],
  }) async {
    await Future<void>.delayed(_latency);
    return MockData.photos(count: 6);
  }
}

class MockPlaceRepository implements PlaceRepository {
  @override
  Future<List<Place>> list() async {
    await Future<void>.delayed(_latency);
    return MockData.places;
  }

  @override
  Future<List<Photo>> photos(List<String> placeIds) async {
    await Future<void>.delayed(_latency);
    return MockData.photos(count: 8);
  }
}

class MockBackupRepository implements BackupRepository {
  @override
  Future<List<String>> missing(List<String> hashes) async => hashes;

  @override
  Future<bool> upload({
    required Uint8List data,
    required String filename,
    required DateTime takenAt,
    required Future<PhotoVersions> Function() versions,
  }) async => true;
}
