import 'dart:ui' show Rect;

import '../data/models.dart';

/// How a model is written to the cache as JSON and read back.
class CacheCodec<T> {
  const CacheCodec(this.encode, this.decode);

  final Object? Function(T) encode;
  final T Function(Object?) decode;
}

CacheCodec<List<T>> listOf<T>(CacheCodec<T> item) => CacheCodec(
  (list) => [for (final e in list) item.encode(e)],
  (json) => [for (final e in json as List) item.decode(e)],
);

int _unix(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
DateTime _at(Object? unix) =>
    DateTime.fromMillisecondsSinceEpoch((unix as int) * 1000);
double _num(Object? n) => (n as num).toDouble();

final photoCodec = CacheCodec<Photo>(
  (p) => [p.id, _unix(p.takenAt), p.isVideo ? 1 : 0, p.blurhash, p.aspect],
  (j) {
    final e = j as List;
    final aspect = _num(e[4]);
    return Photo(
      id: e[0] as String,
      takenAt: _at(e[1]),
      isVideo: e[2] == 1,
      blurhash: e[3] as String,
      aspect: aspect,
      tall: aspect > 0 && aspect < 1,
    );
  },
);

final bucketCodec = CacheCodec<TimelineBucket>(
  (b) => [b.year, b.month, b.count, _unix(b.from), _unix(b.to)],
  (j) {
    final b = j as List;
    return TimelineBucket(
      year: b[0] as int,
      month: b[1] as int,
      count: b[2] as int,
      from: _at(b[3]),
      to: _at(b[4]),
    );
  },
);

final personCodec = CacheCodec<Person>(
  (p) => [p.id, p.name, p.photoCount, p.albumCount, p.seed, p.coverPhotoId],
  (j) {
    final e = j as List;
    return Person(
      id: e[0] as String,
      name: e[1] as String,
      photoCount: e[2] as int,
      albumCount: e[3] as int,
      seed: e[4] as int,
      coverPhotoId: e[5] as String,
    );
  },
);

final albumCodec = CacheCodec<Album>(
  (a) => [
    a.id,
    a.name,
    a.photoCount,
    a.encrypted ? 1 : 0,
    a.videoCover ? 1 : 0,
    a.coverPhotoId,
  ],
  (j) {
    final e = j as List;
    return Album(
      id: e[0] as String,
      name: e[1] as String,
      photoCount: e[2] as int,
      encrypted: e[3] == 1,
      videoCover: e[4] == 1,
      coverPhotoId: e[5] as String,
    );
  },
);

final placeCodec = CacheCodec<Place>(
  (p) => [p.id, p.name, p.photoCount, p.latitude, p.longitude, p.coverPhotoId],
  (j) {
    final e = j as List;
    return Place(
      id: e[0] as String,
      name: e[1] as String,
      photoCount: e[2] as int,
      latitude: _num(e[3]),
      longitude: _num(e[4]),
      coverPhotoId: e[5] as String,
    );
  },
);

AiModelType _type(Object? wire) =>
    AiModelType.values.firstWhere((t) => t.wire == wire);

final aiModelCodec = CacheCodec<AiModel>(
  (m) => [m.id, m.name, m.type.wire, m.active ? 1 : 0],
  (j) {
    final e = j as List;
    return AiModel(
      id: e[0] as String,
      name: e[1] as String,
      type: _type(e[2]),
      active: e[3] == 1,
    );
  },
);

final personDetailsCodec = CacheCodec<PersonDetails>(
  (d) => [
    personCodec.encode(d.person),
    listOf(albumCodec).encode(d.albums),
    listOf(placeCodec).encode(d.places),
    listOf(photoCodec).encode(d.photos),
  ],
  (j) {
    final e = j as List;
    return PersonDetails(
      person: personCodec.decode(e[0]),
      albums: listOf(albumCodec).decode(e[1]),
      places: listOf(placeCodec).decode(e[2]),
      photos: listOf(photoCodec).decode(e[3]),
    );
  },
);

final _faceCodec = CacheCodec<FaceInPhoto>(
  (f) => [f.personId, f.name, f.confidence, f.seed],
  (j) {
    final e = j as List;
    return FaceInPhoto(
      personId: e[0] as String,
      name: e[1] as String,
      confidence: _num(e[2]),
      seed: e[3] as int,
    );
  },
);

final _resultsCodec = CacheCodec<ModelResults>(
  (r) => [
    r.modelName,
    r.type.wire,
    r.pending ? 1 : 0,
    [
      for (final d in r.detections)
        [
          d.label,
          d.confidence,
          d.box.left,
          d.box.top,
          d.box.right,
          d.box.bottom,
        ],
    ],
    [
      for (final c in r.classifications) [c.label, c.confidence],
    ],
  ],
  (j) {
    final e = j as List;
    return ModelResults(
      modelName: e[0] as String,
      type: _type(e[1]),
      pending: e[2] == 1,
      detections: [
        for (final d in e[3] as List)
          Detection(
            label: (d as List)[0] as String,
            confidence: _num(d[1]),
            box: Rect.fromLTRB(_num(d[2]), _num(d[3]), _num(d[4]), _num(d[5])),
          ),
      ],
      classifications: [
        for (final c in e[4] as List)
          Classification(
            label: (c as List)[0] as String,
            confidence: _num(c[1]),
          ),
      ],
    );
  },
);

final photoDetailsCodec = CacheCodec<PhotoDetails>(
  (d) => [
    photoCodec.encode(d.photo),
    d.uploader,
    d.placeName,
    d.iso,
    d.aperture,
    d.encryptedAtRest ? 1 : 0,
    d.favorite ? 1 : 0,
    listOf(_faceCodec).encode(d.faces),
    d.latitude,
    d.longitude,
    d.width,
    d.height,
    d.title,
    d.description,
    d.addedAt == null ? null : _unix(d.addedAt!),
    listOf(_resultsCodec).encode(d.modelResults),
  ],
  (j) {
    final e = j as List;
    return PhotoDetails(
      photo: photoCodec.decode(e[0]),
      uploader: e[1] as String,
      placeName: e[2] as String,
      iso: e[3] as int,
      aperture: _num(e[4]),
      encryptedAtRest: e[5] == 1,
      favorite: e[6] == 1,
      faces: listOf(_faceCodec).decode(e[7]),
      latitude: _num(e[8]),
      longitude: _num(e[9]),
      width: e[10] as int,
      height: e[11] as int,
      title: e[12] as String,
      description: e[13] as String,
      addedAt: e[14] == null ? null : _at(e[14]),
      modelResults: listOf(_resultsCodec).decode(e[15]),
    );
  },
);
