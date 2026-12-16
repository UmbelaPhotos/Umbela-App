// This is a generated file - do not edit.
//
// Generated from v1/item.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

enum Item_Kind { photo, album, person, model, notSet }

/// What goes inside the encrypted data of a row. The server never reads it.
class Item extends $pb.GeneratedMessage {
  factory Item({
    PhotoItem? photo,
    AlbumItem? album,
    PersonItem? person,
    ModelItem? model,
  }) {
    final result = Item._();
    if (photo != null) result.photo = photo;
    if (album != null) result.album = album;
    if (person != null) result.person = person;
    if (model != null) result.model = model;
    return result;
  }

  Item._();

  factory Item.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Item()..mergeFromBuffer(data, registry);
  factory Item.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Item()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, Item_Kind> _Item_KindByTag = {
    2: Item_Kind.photo,
    3: Item_Kind.album,
    4: Item_Kind.person,
    5: Item_Kind.model,
    0: Item_Kind.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Item',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: Item.$_createMessage)
    ..oo(0, [2, 3, 4, 5])
    ..aOM<PhotoItem>(2, _omitFieldNames ? '' : 'photo',
        subBuilder: PhotoItem.$_createMessage)
    ..aOM<AlbumItem>(3, _omitFieldNames ? '' : 'album',
        subBuilder: AlbumItem.$_createMessage)
    ..aOM<PersonItem>(4, _omitFieldNames ? '' : 'person',
        subBuilder: PersonItem.$_createMessage)
    ..aOM<ModelItem>(5, _omitFieldNames ? '' : 'model',
        subBuilder: ModelItem.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Item clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Item copyWith(void Function(Item) updates) =>
      super.copyWith((message) => updates(message as Item)) as Item;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Item() / Item.new instead')
  static Item create() => Item._();
  static $pb.GeneratedMessage $_createMessage() => Item._();
  @$core.override
  Item createEmptyInstance() => Item._();
  @$core.pragma('dart2js:noInline')
  static Item getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Item>(Item.$_createMessage);
  static Item? _defaultInstance;

  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  Item_Kind whichKind() => _Item_KindByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  void clearKind() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(2)
  PhotoItem get photo => $_getN(0);
  @$pb.TagNumber(2)
  set photo(PhotoItem value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPhoto() => $_has(0);
  @$pb.TagNumber(2)
  void clearPhoto() => $_clearField(2);
  @$pb.TagNumber(2)
  PhotoItem ensurePhoto() => $_ensure(0);

  @$pb.TagNumber(3)
  AlbumItem get album => $_getN(1);
  @$pb.TagNumber(3)
  set album(AlbumItem value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasAlbum() => $_has(1);
  @$pb.TagNumber(3)
  void clearAlbum() => $_clearField(3);
  @$pb.TagNumber(3)
  AlbumItem ensureAlbum() => $_ensure(1);

  @$pb.TagNumber(4)
  PersonItem get person => $_getN(2);
  @$pb.TagNumber(4)
  set person(PersonItem value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasPerson() => $_has(2);
  @$pb.TagNumber(4)
  void clearPerson() => $_clearField(4);
  @$pb.TagNumber(4)
  PersonItem ensurePerson() => $_ensure(2);

  @$pb.TagNumber(5)
  ModelItem get model => $_getN(3);
  @$pb.TagNumber(5)
  set model(ModelItem value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasModel() => $_has(3);
  @$pb.TagNumber(5)
  void clearModel() => $_clearField(5);
  @$pb.TagNumber(5)
  ModelItem ensureModel() => $_ensure(3);
}

class PhotoItem extends $pb.GeneratedMessage {
  factory PhotoItem({
    $core.String? filename,
    $core.String? title,
    $core.String? description,
    $core.String? artist,
    $core.int? width,
    $core.int? height,
    $fixnum.Int64? capturedAt,
    $core.double? latitude,
    $core.double? longitude,
    $core.String? blurhash,
    $fixnum.Int64? addedAt,
    $core.bool? favorite,
    $fixnum.Int64? trashedAt,
    $core.Iterable<$core.String>? albumIds,
    $core.String? thumbName,
    $core.String? interName,
    $core.String? origName,
    $core.String? searchModel,
    $core.List<$core.int>? searchVector,
    $core.String? faceModel,
    $core.Iterable<FaceInPhoto>? faces,
    $core.Iterable<ModelResult>? modelResults,
  }) {
    final result = PhotoItem._();
    if (filename != null) result.filename = filename;
    if (title != null) result.title = title;
    if (description != null) result.description = description;
    if (artist != null) result.artist = artist;
    if (width != null) result.width = width;
    if (height != null) result.height = height;
    if (capturedAt != null) result.capturedAt = capturedAt;
    if (latitude != null) result.latitude = latitude;
    if (longitude != null) result.longitude = longitude;
    if (blurhash != null) result.blurhash = blurhash;
    if (addedAt != null) result.addedAt = addedAt;
    if (favorite != null) result.favorite = favorite;
    if (trashedAt != null) result.trashedAt = trashedAt;
    if (albumIds != null) result.albumIds.addAll(albumIds);
    if (thumbName != null) result.thumbName = thumbName;
    if (interName != null) result.interName = interName;
    if (origName != null) result.origName = origName;
    if (searchModel != null) result.searchModel = searchModel;
    if (searchVector != null) result.searchVector = searchVector;
    if (faceModel != null) result.faceModel = faceModel;
    if (faces != null) result.faces.addAll(faces);
    if (modelResults != null) result.modelResults.addAll(modelResults);
    return result;
  }

  PhotoItem._();

  factory PhotoItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PhotoItem()..mergeFromBuffer(data, registry);
  factory PhotoItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PhotoItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PhotoItem',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: PhotoItem.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'filename')
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..aOS(4, _omitFieldNames ? '' : 'artist')
    ..aI(5, _omitFieldNames ? '' : 'width')
    ..aI(6, _omitFieldNames ? '' : 'height')
    ..aInt64(7, _omitFieldNames ? '' : 'capturedAt')
    ..aD(8, _omitFieldNames ? '' : 'latitude')
    ..aD(9, _omitFieldNames ? '' : 'longitude')
    ..aOS(10, _omitFieldNames ? '' : 'blurhash')
    ..aInt64(11, _omitFieldNames ? '' : 'addedAt')
    ..aOB(12, _omitFieldNames ? '' : 'favorite')
    ..aInt64(13, _omitFieldNames ? '' : 'trashedAt')
    ..pPS(14, _omitFieldNames ? '' : 'albumIds')
    ..aOS(15, _omitFieldNames ? '' : 'thumbName')
    ..aOS(16, _omitFieldNames ? '' : 'interName')
    ..aOS(17, _omitFieldNames ? '' : 'origName')
    ..aOS(18, _omitFieldNames ? '' : 'searchModel')
    ..a<$core.List<$core.int>>(
        19, _omitFieldNames ? '' : 'searchVector', $pb.PbFieldType.OY)
    ..aOS(20, _omitFieldNames ? '' : 'faceModel')
    ..pPM<FaceInPhoto>(21, _omitFieldNames ? '' : 'faces',
        subBuilder: FaceInPhoto.$_createMessage)
    ..pPM<ModelResult>(22, _omitFieldNames ? '' : 'modelResults',
        subBuilder: ModelResult.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PhotoItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PhotoItem copyWith(void Function(PhotoItem) updates) =>
      super.copyWith((message) => updates(message as PhotoItem)) as PhotoItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PhotoItem() / PhotoItem.new instead')
  static PhotoItem create() => PhotoItem._();
  static $pb.GeneratedMessage $_createMessage() => PhotoItem._();
  @$core.override
  PhotoItem createEmptyInstance() => PhotoItem._();
  @$core.pragma('dart2js:noInline')
  static PhotoItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PhotoItem>(PhotoItem.$_createMessage);
  static PhotoItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get filename => $_getSZ(0);
  @$pb.TagNumber(1)
  set filename($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasFilename() => $_has(0);
  @$pb.TagNumber(1)
  void clearFilename() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get artist => $_getSZ(3);
  @$pb.TagNumber(4)
  set artist($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasArtist() => $_has(3);
  @$pb.TagNumber(4)
  void clearArtist() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get width => $_getIZ(4);
  @$pb.TagNumber(5)
  set width($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasWidth() => $_has(4);
  @$pb.TagNumber(5)
  void clearWidth() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get height => $_getIZ(5);
  @$pb.TagNumber(6)
  set height($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHeight() => $_has(5);
  @$pb.TagNumber(6)
  void clearHeight() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get capturedAt => $_getI64(6);
  @$pb.TagNumber(7)
  set capturedAt($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCapturedAt() => $_has(6);
  @$pb.TagNumber(7)
  void clearCapturedAt() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.double get latitude => $_getN(7);
  @$pb.TagNumber(8)
  set latitude($core.double value) => $_setDouble(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLatitude() => $_has(7);
  @$pb.TagNumber(8)
  void clearLatitude() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.double get longitude => $_getN(8);
  @$pb.TagNumber(9)
  set longitude($core.double value) => $_setDouble(8, value);
  @$pb.TagNumber(9)
  $core.bool hasLongitude() => $_has(8);
  @$pb.TagNumber(9)
  void clearLongitude() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get blurhash => $_getSZ(9);
  @$pb.TagNumber(10)
  set blurhash($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasBlurhash() => $_has(9);
  @$pb.TagNumber(10)
  void clearBlurhash() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get addedAt => $_getI64(10);
  @$pb.TagNumber(11)
  set addedAt($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasAddedAt() => $_has(10);
  @$pb.TagNumber(11)
  void clearAddedAt() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.bool get favorite => $_getBF(11);
  @$pb.TagNumber(12)
  set favorite($core.bool value) => $_setBool(11, value);
  @$pb.TagNumber(12)
  $core.bool hasFavorite() => $_has(11);
  @$pb.TagNumber(12)
  void clearFavorite() => $_clearField(12);

  /// Unix time it went to the trash, 0 when it is not there.
  @$pb.TagNumber(13)
  $fixnum.Int64 get trashedAt => $_getI64(12);
  @$pb.TagNumber(13)
  set trashedAt($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasTrashedAt() => $_has(12);
  @$pb.TagNumber(13)
  void clearTrashedAt() => $_clearField(13);

  @$pb.TagNumber(14)
  $pb.PbList<$core.String> get albumIds => $_getList(13);

  /// Names of the encrypted files.
  @$pb.TagNumber(15)
  $core.String get thumbName => $_getSZ(14);
  @$pb.TagNumber(15)
  set thumbName($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasThumbName() => $_has(14);
  @$pb.TagNumber(15)
  void clearThumbName() => $_clearField(15);

  @$pb.TagNumber(16)
  $core.String get interName => $_getSZ(15);
  @$pb.TagNumber(16)
  set interName($core.String value) => $_setString(15, value);
  @$pb.TagNumber(16)
  $core.bool hasInterName() => $_has(15);
  @$pb.TagNumber(16)
  void clearInterName() => $_clearField(16);

  @$pb.TagNumber(17)
  $core.String get origName => $_getSZ(16);
  @$pb.TagNumber(17)
  set origName($core.String value) => $_setString(16, value);
  @$pb.TagNumber(17)
  $core.bool hasOrigName() => $_has(16);
  @$pb.TagNumber(17)
  void clearOrigName() => $_clearField(17);

  /// What the models found, by the phone or the CLI that added it. The model
  /// that did it is empty while pending. Vectors are float32, little endian.
  @$pb.TagNumber(18)
  $core.String get searchModel => $_getSZ(17);
  @$pb.TagNumber(18)
  set searchModel($core.String value) => $_setString(17, value);
  @$pb.TagNumber(18)
  $core.bool hasSearchModel() => $_has(17);
  @$pb.TagNumber(18)
  void clearSearchModel() => $_clearField(18);

  @$pb.TagNumber(19)
  $core.List<$core.int> get searchVector => $_getN(18);
  @$pb.TagNumber(19)
  set searchVector($core.List<$core.int> value) => $_setBytes(18, value);
  @$pb.TagNumber(19)
  $core.bool hasSearchVector() => $_has(18);
  @$pb.TagNumber(19)
  void clearSearchVector() => $_clearField(19);

  @$pb.TagNumber(20)
  $core.String get faceModel => $_getSZ(19);
  @$pb.TagNumber(20)
  set faceModel($core.String value) => $_setString(19, value);
  @$pb.TagNumber(20)
  $core.bool hasFaceModel() => $_has(19);
  @$pb.TagNumber(20)
  void clearFaceModel() => $_clearField(20);

  @$pb.TagNumber(21)
  $pb.PbList<FaceInPhoto> get faces => $_getList(20);

  /// One for each model of the user that has looked at the photo.
  @$pb.TagNumber(22)
  $pb.PbList<ModelResult> get modelResults => $_getList(21);
}

/// A face of a photo. The box goes from 0 to 1 over the upright photo.
class FaceInPhoto extends $pb.GeneratedMessage {
  factory FaceInPhoto({
    $core.String? personId,
    $core.double? minX,
    $core.double? minY,
    $core.double? maxX,
    $core.double? maxY,
    $core.double? confidence,
    $core.List<$core.int>? embedding,
  }) {
    final result = FaceInPhoto._();
    if (personId != null) result.personId = personId;
    if (minX != null) result.minX = minX;
    if (minY != null) result.minY = minY;
    if (maxX != null) result.maxX = maxX;
    if (maxY != null) result.maxY = maxY;
    if (confidence != null) result.confidence = confidence;
    if (embedding != null) result.embedding = embedding;
    return result;
  }

  FaceInPhoto._();

  factory FaceInPhoto.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FaceInPhoto()..mergeFromBuffer(data, registry);
  factory FaceInPhoto.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FaceInPhoto()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FaceInPhoto',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: FaceInPhoto.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'personId')
    ..aD(2, _omitFieldNames ? '' : 'minX', fieldType: $pb.PbFieldType.OF)
    ..aD(3, _omitFieldNames ? '' : 'minY', fieldType: $pb.PbFieldType.OF)
    ..aD(4, _omitFieldNames ? '' : 'maxX', fieldType: $pb.PbFieldType.OF)
    ..aD(5, _omitFieldNames ? '' : 'maxY', fieldType: $pb.PbFieldType.OF)
    ..aD(6, _omitFieldNames ? '' : 'confidence', fieldType: $pb.PbFieldType.OF)
    ..a<$core.List<$core.int>>(
        7, _omitFieldNames ? '' : 'embedding', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FaceInPhoto clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FaceInPhoto copyWith(void Function(FaceInPhoto) updates) =>
      super.copyWith((message) => updates(message as FaceInPhoto))
          as FaceInPhoto;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FaceInPhoto() / FaceInPhoto.new instead')
  static FaceInPhoto create() => FaceInPhoto._();
  static $pb.GeneratedMessage $_createMessage() => FaceInPhoto._();
  @$core.override
  FaceInPhoto createEmptyInstance() => FaceInPhoto._();
  @$core.pragma('dart2js:noInline')
  static FaceInPhoto getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FaceInPhoto>(
          FaceInPhoto.$_createMessage);
  static FaceInPhoto? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get personId => $_getSZ(0);
  @$pb.TagNumber(1)
  set personId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPersonId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPersonId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.double get minX => $_getN(1);
  @$pb.TagNumber(2)
  set minX($core.double value) => $_setFloat(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMinX() => $_has(1);
  @$pb.TagNumber(2)
  void clearMinX() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.double get minY => $_getN(2);
  @$pb.TagNumber(3)
  set minY($core.double value) => $_setFloat(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMinY() => $_has(2);
  @$pb.TagNumber(3)
  void clearMinY() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.double get maxX => $_getN(3);
  @$pb.TagNumber(4)
  set maxX($core.double value) => $_setFloat(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMaxX() => $_has(3);
  @$pb.TagNumber(4)
  void clearMaxX() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.double get maxY => $_getN(4);
  @$pb.TagNumber(5)
  set maxY($core.double value) => $_setFloat(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMaxY() => $_has(4);
  @$pb.TagNumber(5)
  void clearMaxY() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.double get confidence => $_getN(5);
  @$pb.TagNumber(6)
  set confidence($core.double value) => $_setFloat(5, value);
  @$pb.TagNumber(6)
  $core.bool hasConfidence() => $_has(5);
  @$pb.TagNumber(6)
  void clearConfidence() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.List<$core.int> get embedding => $_getN(6);
  @$pb.TagNumber(7)
  set embedding($core.List<$core.int> value) => $_setBytes(6, value);
  @$pb.TagNumber(7)
  $core.bool hasEmbedding() => $_has(6);
  @$pb.TagNumber(7)
  void clearEmbedding() => $_clearField(7);
}

class ModelResult extends $pb.GeneratedMessage {
  factory ModelResult({
    $core.String? modelId,
    $core.Iterable<FoundObject>? objects,
    $core.Iterable<FoundClass>? classes,
  }) {
    final result = ModelResult._();
    if (modelId != null) result.modelId = modelId;
    if (objects != null) result.objects.addAll(objects);
    if (classes != null) result.classes.addAll(classes);
    return result;
  }

  ModelResult._();

  factory ModelResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelResult()..mergeFromBuffer(data, registry);
  factory ModelResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelResult()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: ModelResult.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'modelId')
    ..pPM<FoundObject>(2, _omitFieldNames ? '' : 'objects',
        subBuilder: FoundObject.$_createMessage)
    ..pPM<FoundClass>(3, _omitFieldNames ? '' : 'classes',
        subBuilder: FoundClass.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelResult copyWith(void Function(ModelResult) updates) =>
      super.copyWith((message) => updates(message as ModelResult))
          as ModelResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelResult() / ModelResult.new instead')
  static ModelResult create() => ModelResult._();
  static $pb.GeneratedMessage $_createMessage() => ModelResult._();
  @$core.override
  ModelResult createEmptyInstance() => ModelResult._();
  @$core.pragma('dart2js:noInline')
  static ModelResult getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ModelResult>(
          ModelResult.$_createMessage);
  static ModelResult? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get modelId => $_getSZ(0);
  @$pb.TagNumber(1)
  set modelId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasModelId() => $_has(0);
  @$pb.TagNumber(1)
  void clearModelId() => $_clearField(1);

  /// What a detector found, or else a classifier.
  @$pb.TagNumber(2)
  $pb.PbList<FoundObject> get objects => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<FoundClass> get classes => $_getList(2);
}

/// The box goes from 0 to 1 over the upright photo.
class FoundObject extends $pb.GeneratedMessage {
  factory FoundObject({
    $core.String? label,
    $core.double? confidence,
    $core.double? minX,
    $core.double? minY,
    $core.double? maxX,
    $core.double? maxY,
  }) {
    final result = FoundObject._();
    if (label != null) result.label = label;
    if (confidence != null) result.confidence = confidence;
    if (minX != null) result.minX = minX;
    if (minY != null) result.minY = minY;
    if (maxX != null) result.maxX = maxX;
    if (maxY != null) result.maxY = maxY;
    return result;
  }

  FoundObject._();

  factory FoundObject.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FoundObject()..mergeFromBuffer(data, registry);
  factory FoundObject.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FoundObject()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FoundObject',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: FoundObject.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'label')
    ..aD(2, _omitFieldNames ? '' : 'confidence', fieldType: $pb.PbFieldType.OF)
    ..aD(3, _omitFieldNames ? '' : 'minX', fieldType: $pb.PbFieldType.OF)
    ..aD(4, _omitFieldNames ? '' : 'minY', fieldType: $pb.PbFieldType.OF)
    ..aD(5, _omitFieldNames ? '' : 'maxX', fieldType: $pb.PbFieldType.OF)
    ..aD(6, _omitFieldNames ? '' : 'maxY', fieldType: $pb.PbFieldType.OF)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FoundObject clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FoundObject copyWith(void Function(FoundObject) updates) =>
      super.copyWith((message) => updates(message as FoundObject))
          as FoundObject;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FoundObject() / FoundObject.new instead')
  static FoundObject create() => FoundObject._();
  static $pb.GeneratedMessage $_createMessage() => FoundObject._();
  @$core.override
  FoundObject createEmptyInstance() => FoundObject._();
  @$core.pragma('dart2js:noInline')
  static FoundObject getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FoundObject>(
          FoundObject.$_createMessage);
  static FoundObject? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get label => $_getSZ(0);
  @$pb.TagNumber(1)
  set label($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLabel() => $_has(0);
  @$pb.TagNumber(1)
  void clearLabel() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.double get confidence => $_getN(1);
  @$pb.TagNumber(2)
  set confidence($core.double value) => $_setFloat(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConfidence() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfidence() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.double get minX => $_getN(2);
  @$pb.TagNumber(3)
  set minX($core.double value) => $_setFloat(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMinX() => $_has(2);
  @$pb.TagNumber(3)
  void clearMinX() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.double get minY => $_getN(3);
  @$pb.TagNumber(4)
  set minY($core.double value) => $_setFloat(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMinY() => $_has(3);
  @$pb.TagNumber(4)
  void clearMinY() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.double get maxX => $_getN(4);
  @$pb.TagNumber(5)
  set maxX($core.double value) => $_setFloat(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMaxX() => $_has(4);
  @$pb.TagNumber(5)
  void clearMaxX() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.double get maxY => $_getN(5);
  @$pb.TagNumber(6)
  set maxY($core.double value) => $_setFloat(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMaxY() => $_has(5);
  @$pb.TagNumber(6)
  void clearMaxY() => $_clearField(6);
}

class FoundClass extends $pb.GeneratedMessage {
  factory FoundClass({
    $core.String? label,
    $core.double? confidence,
  }) {
    final result = FoundClass._();
    if (label != null) result.label = label;
    if (confidence != null) result.confidence = confidence;
    return result;
  }

  FoundClass._();

  factory FoundClass.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FoundClass()..mergeFromBuffer(data, registry);
  factory FoundClass.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FoundClass()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FoundClass',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: FoundClass.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'label')
    ..aD(2, _omitFieldNames ? '' : 'confidence', fieldType: $pb.PbFieldType.OF)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FoundClass clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FoundClass copyWith(void Function(FoundClass) updates) =>
      super.copyWith((message) => updates(message as FoundClass)) as FoundClass;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FoundClass() / FoundClass.new instead')
  static FoundClass create() => FoundClass._();
  static $pb.GeneratedMessage $_createMessage() => FoundClass._();
  @$core.override
  FoundClass createEmptyInstance() => FoundClass._();
  @$core.pragma('dart2js:noInline')
  static FoundClass getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FoundClass>(FoundClass.$_createMessage);
  static FoundClass? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get label => $_getSZ(0);
  @$pb.TagNumber(1)
  set label($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLabel() => $_has(0);
  @$pb.TagNumber(1)
  void clearLabel() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.double get confidence => $_getN(1);
  @$pb.TagNumber(2)
  set confidence($core.double value) => $_setFloat(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConfidence() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfidence() => $_clearField(2);
}

/// A detection or classification model the user added. Its file is encrypted in
/// parts of part_size bytes, the last one shorter.
class ModelItem extends $pb.GeneratedMessage {
  factory ModelItem({
    $core.String? name,
    $core.bool? detection,
    $core.String? sha256,
    $fixnum.Int64? size,
    $core.int? partSize,
    $core.Iterable<$core.String>? partNames,
    $core.double? threshold,
    $core.int? inputWidth,
    $core.int? inputHeight,
    $core.Iterable<$core.String>? labels,
  }) {
    final result = ModelItem._();
    if (name != null) result.name = name;
    if (detection != null) result.detection = detection;
    if (sha256 != null) result.sha256 = sha256;
    if (size != null) result.size = size;
    if (partSize != null) result.partSize = partSize;
    if (partNames != null) result.partNames.addAll(partNames);
    if (threshold != null) result.threshold = threshold;
    if (inputWidth != null) result.inputWidth = inputWidth;
    if (inputHeight != null) result.inputHeight = inputHeight;
    if (labels != null) result.labels.addAll(labels);
    return result;
  }

  ModelItem._();

  factory ModelItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelItem()..mergeFromBuffer(data, registry);
  factory ModelItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ModelItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ModelItem',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: ModelItem.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOB(2, _omitFieldNames ? '' : 'detection')
    ..aOS(3, _omitFieldNames ? '' : 'sha256')
    ..aInt64(4, _omitFieldNames ? '' : 'size')
    ..aI(5, _omitFieldNames ? '' : 'partSize')
    ..pPS(6, _omitFieldNames ? '' : 'partNames')
    ..aD(7, _omitFieldNames ? '' : 'threshold', fieldType: $pb.PbFieldType.OF)
    ..aI(8, _omitFieldNames ? '' : 'inputWidth')
    ..aI(9, _omitFieldNames ? '' : 'inputHeight')
    ..pPS(10, _omitFieldNames ? '' : 'labels')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ModelItem copyWith(void Function(ModelItem) updates) =>
      super.copyWith((message) => updates(message as ModelItem)) as ModelItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ModelItem() / ModelItem.new instead')
  static ModelItem create() => ModelItem._();
  static $pb.GeneratedMessage $_createMessage() => ModelItem._();
  @$core.override
  ModelItem createEmptyInstance() => ModelItem._();
  @$core.pragma('dart2js:noInline')
  static ModelItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ModelItem>(ModelItem.$_createMessage);
  static ModelItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  /// A detector, or else a classifier.
  @$pb.TagNumber(2)
  $core.bool get detection => $_getBF(1);
  @$pb.TagNumber(2)
  set detection($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDetection() => $_has(1);
  @$pb.TagNumber(2)
  void clearDetection() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get sha256 => $_getSZ(2);
  @$pb.TagNumber(3)
  set sha256($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSha256() => $_has(2);
  @$pb.TagNumber(3)
  void clearSha256() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get size => $_getI64(3);
  @$pb.TagNumber(4)
  set size($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get partSize => $_getIZ(4);
  @$pb.TagNumber(5)
  set partSize($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPartSize() => $_has(4);
  @$pb.TagNumber(5)
  void clearPartSize() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get partNames => $_getList(5);

  /// Minimum score of a result.
  @$pb.TagNumber(7)
  $core.double get threshold => $_getN(6);
  @$pb.TagNumber(7)
  set threshold($core.double value) => $_setFloat(6, value);
  @$pb.TagNumber(7)
  $core.bool hasThreshold() => $_has(6);
  @$pb.TagNumber(7)
  void clearThreshold() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.int get inputWidth => $_getIZ(7);
  @$pb.TagNumber(8)
  set inputWidth($core.int value) => $_setSignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasInputWidth() => $_has(7);
  @$pb.TagNumber(8)
  void clearInputWidth() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.int get inputHeight => $_getIZ(8);
  @$pb.TagNumber(9)
  set inputHeight($core.int value) => $_setSignedInt32(8, value);
  @$pb.TagNumber(9)
  $core.bool hasInputHeight() => $_has(8);
  @$pb.TagNumber(9)
  void clearInputHeight() => $_clearField(9);

  @$pb.TagNumber(10)
  $pb.PbList<$core.String> get labels => $_getList(9);
}

/// A group of faces of the same individual.
class PersonItem extends $pb.GeneratedMessage {
  factory PersonItem({
    $core.String? name,
    $core.String? coverPhotoId,
  }) {
    final result = PersonItem._();
    if (name != null) result.name = name;
    if (coverPhotoId != null) result.coverPhotoId = coverPhotoId;
    return result;
  }

  PersonItem._();

  factory PersonItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PersonItem()..mergeFromBuffer(data, registry);
  factory PersonItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PersonItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PersonItem',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: PersonItem.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'coverPhotoId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PersonItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PersonItem copyWith(void Function(PersonItem) updates) =>
      super.copyWith((message) => updates(message as PersonItem)) as PersonItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PersonItem() / PersonItem.new instead')
  static PersonItem create() => PersonItem._();
  static $pb.GeneratedMessage $_createMessage() => PersonItem._();
  @$core.override
  PersonItem createEmptyInstance() => PersonItem._();
  @$core.pragma('dart2js:noInline')
  static PersonItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PersonItem>(PersonItem.$_createMessage);
  static PersonItem? _defaultInstance;

  /// Empty until the user names them.
  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get coverPhotoId => $_getSZ(1);
  @$pb.TagNumber(2)
  set coverPhotoId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCoverPhotoId() => $_has(1);
  @$pb.TagNumber(2)
  void clearCoverPhotoId() => $_clearField(2);
}

class AlbumItem extends $pb.GeneratedMessage {
  factory AlbumItem({
    $core.String? name,
    $core.String? description,
    $core.String? coverPhotoId,
    $fixnum.Int64? updatedAt,
  }) {
    final result = AlbumItem._();
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (coverPhotoId != null) result.coverPhotoId = coverPhotoId;
    if (updatedAt != null) result.updatedAt = updatedAt;
    return result;
  }

  AlbumItem._();

  factory AlbumItem.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AlbumItem()..mergeFromBuffer(data, registry);
  factory AlbumItem.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AlbumItem()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AlbumItem',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: AlbumItem.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'description')
    ..aOS(3, _omitFieldNames ? '' : 'coverPhotoId')
    ..aInt64(4, _omitFieldNames ? '' : 'updatedAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AlbumItem clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AlbumItem copyWith(void Function(AlbumItem) updates) =>
      super.copyWith((message) => updates(message as AlbumItem)) as AlbumItem;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AlbumItem() / AlbumItem.new instead')
  static AlbumItem create() => AlbumItem._();
  static $pb.GeneratedMessage $_createMessage() => AlbumItem._();
  @$core.override
  AlbumItem createEmptyInstance() => AlbumItem._();
  @$core.pragma('dart2js:noInline')
  static AlbumItem getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AlbumItem>(AlbumItem.$_createMessage);
  static AlbumItem? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get description => $_getSZ(1);
  @$pb.TagNumber(2)
  set description($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDescription() => $_has(1);
  @$pb.TagNumber(2)
  void clearDescription() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get coverPhotoId => $_getSZ(2);
  @$pb.TagNumber(3)
  set coverPhotoId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCoverPhotoId() => $_has(2);
  @$pb.TagNumber(3)
  void clearCoverPhotoId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get updatedAt => $_getI64(3);
  @$pb.TagNumber(4)
  set updatedAt($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUpdatedAt() => $_has(3);
  @$pb.TagNumber(4)
  void clearUpdatedAt() => $_clearField(4);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
