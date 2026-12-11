import 'dart:ui' show Rect;

class Photo {
  const Photo({
    required this.id,
    required this.takenAt,
    this.isVideo = false,
    this.tall = false,
    this.blurhash = '',
    this.aspect = 0,
  });

  final String id;
  final DateTime takenAt;
  final bool isVideo;

  /// Tiny text placeholder shown until the thumbnail arrives. May be empty.
  final String blurhash;

  /// Masonry hint: tall cells span two rows.
  final bool tall;

  /// width / height, or 0 when unknown.
  final double aspect;

  /// Aspect used to lay the photo out; unknown ones follow [tall], and
  /// extreme panoramas are limited so a row never gets absurdly short.
  double get layoutAspect =>
      (aspect > 0 ? aspect : (tall ? 0.75 : 1.33)).clamp(0.5, 2.2);
}

/// A photo in the trash and when it was sent there.
class TrashedPhoto {
  const TrashedPhoto(this.photo, this.deletedAt);
  final Photo photo;
  final DateTime deletedAt;
}

/// Photos taken in one calendar month (viewer's time zone). `from`..`to` is
/// the inclusive range to ask the server for exactly this month.
class TimelineBucket {
  const TimelineBucket({
    required this.year,
    required this.month,
    required this.count,
    required this.from,
    required this.to,
  });

  final int year;
  final int month;
  final int count;
  final DateTime from;
  final DateTime to;

  /// Unique and ordered: later months have bigger keys.
  int get key => year * 12 + month - 1;

  bool contains(DateTime t) => !t.isBefore(from) && !t.isAfter(to);
}

class Person {
  const Person({
    required this.id,
    required this.name,
    required this.photoCount,
    this.albumCount = 0,
    this.seed = 0,
    this.coverPhotoId = '',
  });

  final String id;

  /// Empty when the face has not been labelled yet.
  final String name;
  final int photoCount;
  final int albumCount;
  final int seed;

  /// Photo shown as the person's picture; empty when there is none.
  final String coverPhotoId;

  bool get isAnonymous => name.isEmpty;
}

class Album {
  const Album({
    required this.id,
    required this.name,
    required this.photoCount,
    this.encrypted = true,
    this.videoCover = false,
    this.coverPhotoId = '',
  });

  final String id;
  final String name;
  final int photoCount;
  final bool encrypted;
  final bool videoCover;

  /// Photo shown as the album's picture; empty when there is none.
  final String coverPhotoId;
}

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.photoCount,
    this.latitude = 0,
    this.longitude = 0,
    this.coverPhotoId = '',
  });

  final String id;
  final String name;
  final int photoCount;
  final double latitude;
  final double longitude;
  final String coverPhotoId;
}

class FaceInPhoto {
  const FaceInPhoto({
    required this.personId,
    required this.name,
    required this.confidence,
    this.seed = 0,
  });

  final String personId;
  final String name;

  /// 0..1
  final double confidence;
  final int seed;
}

class PhotoDetails {
  const PhotoDetails({
    required this.photo,
    required this.uploader,
    required this.placeName,
    required this.iso,
    required this.aperture,
    required this.encryptedAtRest,
    required this.faces,
    this.favorite = false,
    this.latitude = 0,
    this.longitude = 0,
    this.width = 0,
    this.height = 0,
    this.title = '',
    this.description = '',
    this.addedAt,
    this.modelResults = const [],
  });

  final Photo photo;
  final String uploader;
  final String placeName;
  final int iso;
  final double aperture;
  final bool encryptedAtRest;
  final bool favorite;
  final List<FaceInPhoto> faces;

  /// 0, 0 when the photo has no GPS.
  final double latitude;
  final double longitude;
  final int width;
  final int height;
  final String title;
  final String description;

  /// When the photo reached the vault; null when unknown.
  final DateTime? addedAt;

  /// One for each detection or classification model that is on.
  final List<ModelResults> modelResults;

  bool get hasLocation => latitude != 0 || longitude != 0;
}

class PersonDetails {
  const PersonDetails({
    required this.person,
    required this.albums,
    required this.places,
    required this.photos,
  });

  final Person person;
  final List<Album> albums;
  final List<Place> places;
  final List<Photo> photos;
}

enum AiModelType {
  faceDetection('face_detection'),
  faceEmbedding('face_embedding'),
  search('search'),
  detection('detection'),
  classification('classification');

  const AiModelType(this.wire);

  /// Name the server knows the type by.
  final String wire;

  /// True when exactly one model of the type is in use, the bundled one if no
  /// other is selected. The other types turn each model on or off.
  bool get single => this != detection && this != classification;
}

/// A model the user added to the server. Bundled models are not listed.
class AiModel {
  const AiModel({
    required this.id,
    required this.name,
    required this.type,
    this.active = false,
  });

  final String id;
  final String name;
  final AiModelType type;

  /// Selected, or turned on.
  final bool active;
}

class Detection {
  const Detection({
    required this.label,
    required this.confidence,
    required this.box,
  });

  final String label;

  /// 0..1
  final double confidence;

  /// Relative to the photo: 0 is the top/left edge and 1 the bottom/right one.
  final Rect box;
}

class Classification {
  const Classification({required this.label, required this.confidence});

  final String label;

  /// 0..1
  final double confidence;
}

/// What a detection or classification model saw in a photo.
class ModelResults {
  const ModelResults({
    required this.modelName,
    required this.type,
    this.pending = false,
    this.detections = const [],
    this.classifications = const [],
  });

  final String modelName;
  final AiModelType type;

  /// The model has not processed the photo yet.
  final bool pending;
  final List<Detection> detections;
  final List<Classification> classifications;
}
