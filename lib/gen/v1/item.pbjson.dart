// This is a generated file - do not edit.
//
// Generated from v1/item.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use itemDescriptor instead')
const Item$json = {
  '1': 'Item',
  '2': [
    {
      '1': 'photo',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.umbela.v1.PhotoItem',
      '9': 0,
      '10': 'photo'
    },
    {
      '1': 'album',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.umbela.v1.AlbumItem',
      '9': 0,
      '10': 'album'
    },
    {
      '1': 'person',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.umbela.v1.PersonItem',
      '9': 0,
      '10': 'person'
    },
    {
      '1': 'model',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.umbela.v1.ModelItem',
      '9': 0,
      '10': 'model'
    },
  ],
  '8': [
    {'1': 'kind'},
  ],
};

/// Descriptor for `Item`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List itemDescriptor = $convert.base64Decode(
    'CgRJdGVtEiwKBXBob3RvGAIgASgLMhQudW1iZWxhLnYxLlBob3RvSXRlbUgAUgVwaG90bxIsCg'
    'VhbGJ1bRgDIAEoCzIULnVtYmVsYS52MS5BbGJ1bUl0ZW1IAFIFYWxidW0SLwoGcGVyc29uGAQg'
    'ASgLMhUudW1iZWxhLnYxLlBlcnNvbkl0ZW1IAFIGcGVyc29uEiwKBW1vZGVsGAUgASgLMhQudW'
    '1iZWxhLnYxLk1vZGVsSXRlbUgAUgVtb2RlbEIGCgRraW5k');

@$core.Deprecated('Use photoItemDescriptor instead')
const PhotoItem$json = {
  '1': 'PhotoItem',
  '2': [
    {'1': 'filename', '3': 1, '4': 1, '5': 9, '10': 'filename'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'artist', '3': 4, '4': 1, '5': 9, '10': 'artist'},
    {'1': 'width', '3': 5, '4': 1, '5': 5, '10': 'width'},
    {'1': 'height', '3': 6, '4': 1, '5': 5, '10': 'height'},
    {'1': 'captured_at', '3': 7, '4': 1, '5': 3, '10': 'capturedAt'},
    {'1': 'latitude', '3': 8, '4': 1, '5': 1, '10': 'latitude'},
    {'1': 'longitude', '3': 9, '4': 1, '5': 1, '10': 'longitude'},
    {'1': 'blurhash', '3': 10, '4': 1, '5': 9, '10': 'blurhash'},
    {'1': 'added_at', '3': 11, '4': 1, '5': 3, '10': 'addedAt'},
    {'1': 'favorite', '3': 12, '4': 1, '5': 8, '10': 'favorite'},
    {'1': 'trashed_at', '3': 13, '4': 1, '5': 3, '10': 'trashedAt'},
    {'1': 'album_ids', '3': 14, '4': 3, '5': 9, '10': 'albumIds'},
    {'1': 'thumb_name', '3': 15, '4': 1, '5': 9, '10': 'thumbName'},
    {'1': 'inter_name', '3': 16, '4': 1, '5': 9, '10': 'interName'},
    {'1': 'orig_name', '3': 17, '4': 1, '5': 9, '10': 'origName'},
    {'1': 'search_model', '3': 18, '4': 1, '5': 9, '10': 'searchModel'},
    {'1': 'search_vector', '3': 19, '4': 1, '5': 12, '10': 'searchVector'},
    {'1': 'face_model', '3': 20, '4': 1, '5': 9, '10': 'faceModel'},
    {
      '1': 'faces',
      '3': 21,
      '4': 3,
      '5': 11,
      '6': '.umbela.v1.FaceInPhoto',
      '10': 'faces'
    },
    {
      '1': 'model_results',
      '3': 22,
      '4': 3,
      '5': 11,
      '6': '.umbela.v1.ModelResult',
      '10': 'modelResults'
    },
  ],
};

/// Descriptor for `PhotoItem`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List photoItemDescriptor = $convert.base64Decode(
    'CglQaG90b0l0ZW0SGgoIZmlsZW5hbWUYASABKAlSCGZpbGVuYW1lEhQKBXRpdGxlGAIgASgJUg'
    'V0aXRsZRIgCgtkZXNjcmlwdGlvbhgDIAEoCVILZGVzY3JpcHRpb24SFgoGYXJ0aXN0GAQgASgJ'
    'UgZhcnRpc3QSFAoFd2lkdGgYBSABKAVSBXdpZHRoEhYKBmhlaWdodBgGIAEoBVIGaGVpZ2h0Eh'
    '8KC2NhcHR1cmVkX2F0GAcgASgDUgpjYXB0dXJlZEF0EhoKCGxhdGl0dWRlGAggASgBUghsYXRp'
    'dHVkZRIcCglsb25naXR1ZGUYCSABKAFSCWxvbmdpdHVkZRIaCghibHVyaGFzaBgKIAEoCVIIYm'
    'x1cmhhc2gSGQoIYWRkZWRfYXQYCyABKANSB2FkZGVkQXQSGgoIZmF2b3JpdGUYDCABKAhSCGZh'
    'dm9yaXRlEh0KCnRyYXNoZWRfYXQYDSABKANSCXRyYXNoZWRBdBIbCglhbGJ1bV9pZHMYDiADKA'
    'lSCGFsYnVtSWRzEh0KCnRodW1iX25hbWUYDyABKAlSCXRodW1iTmFtZRIdCgppbnRlcl9uYW1l'
    'GBAgASgJUglpbnRlck5hbWUSGwoJb3JpZ19uYW1lGBEgASgJUghvcmlnTmFtZRIhCgxzZWFyY2'
    'hfbW9kZWwYEiABKAlSC3NlYXJjaE1vZGVsEiMKDXNlYXJjaF92ZWN0b3IYEyABKAxSDHNlYXJj'
    'aFZlY3RvchIdCgpmYWNlX21vZGVsGBQgASgJUglmYWNlTW9kZWwSLAoFZmFjZXMYFSADKAsyFi'
    '51bWJlbGEudjEuRmFjZUluUGhvdG9SBWZhY2VzEjsKDW1vZGVsX3Jlc3VsdHMYFiADKAsyFi51'
    'bWJlbGEudjEuTW9kZWxSZXN1bHRSDG1vZGVsUmVzdWx0cw==');

@$core.Deprecated('Use faceInPhotoDescriptor instead')
const FaceInPhoto$json = {
  '1': 'FaceInPhoto',
  '2': [
    {'1': 'person_id', '3': 1, '4': 1, '5': 9, '10': 'personId'},
    {'1': 'min_x', '3': 2, '4': 1, '5': 2, '10': 'minX'},
    {'1': 'min_y', '3': 3, '4': 1, '5': 2, '10': 'minY'},
    {'1': 'max_x', '3': 4, '4': 1, '5': 2, '10': 'maxX'},
    {'1': 'max_y', '3': 5, '4': 1, '5': 2, '10': 'maxY'},
    {'1': 'confidence', '3': 6, '4': 1, '5': 2, '10': 'confidence'},
    {'1': 'embedding', '3': 7, '4': 1, '5': 12, '10': 'embedding'},
  ],
};

/// Descriptor for `FaceInPhoto`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List faceInPhotoDescriptor = $convert.base64Decode(
    'CgtGYWNlSW5QaG90bxIbCglwZXJzb25faWQYASABKAlSCHBlcnNvbklkEhMKBW1pbl94GAIgAS'
    'gCUgRtaW5YEhMKBW1pbl95GAMgASgCUgRtaW5ZEhMKBW1heF94GAQgASgCUgRtYXhYEhMKBW1h'
    'eF95GAUgASgCUgRtYXhZEh4KCmNvbmZpZGVuY2UYBiABKAJSCmNvbmZpZGVuY2USHAoJZW1iZW'
    'RkaW5nGAcgASgMUgllbWJlZGRpbmc=');

@$core.Deprecated('Use modelResultDescriptor instead')
const ModelResult$json = {
  '1': 'ModelResult',
  '2': [
    {'1': 'model_id', '3': 1, '4': 1, '5': 9, '10': 'modelId'},
    {
      '1': 'objects',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.umbela.v1.FoundObject',
      '10': 'objects'
    },
    {
      '1': 'classes',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.umbela.v1.FoundClass',
      '10': 'classes'
    },
  ],
};

/// Descriptor for `ModelResult`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelResultDescriptor = $convert.base64Decode(
    'CgtNb2RlbFJlc3VsdBIZCghtb2RlbF9pZBgBIAEoCVIHbW9kZWxJZBIwCgdvYmplY3RzGAIgAy'
    'gLMhYudW1iZWxhLnYxLkZvdW5kT2JqZWN0UgdvYmplY3RzEi8KB2NsYXNzZXMYAyADKAsyFS51'
    'bWJlbGEudjEuRm91bmRDbGFzc1IHY2xhc3Nlcw==');

@$core.Deprecated('Use foundObjectDescriptor instead')
const FoundObject$json = {
  '1': 'FoundObject',
  '2': [
    {'1': 'label', '3': 1, '4': 1, '5': 9, '10': 'label'},
    {'1': 'confidence', '3': 2, '4': 1, '5': 2, '10': 'confidence'},
    {'1': 'min_x', '3': 3, '4': 1, '5': 2, '10': 'minX'},
    {'1': 'min_y', '3': 4, '4': 1, '5': 2, '10': 'minY'},
    {'1': 'max_x', '3': 5, '4': 1, '5': 2, '10': 'maxX'},
    {'1': 'max_y', '3': 6, '4': 1, '5': 2, '10': 'maxY'},
  ],
};

/// Descriptor for `FoundObject`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List foundObjectDescriptor = $convert.base64Decode(
    'CgtGb3VuZE9iamVjdBIUCgVsYWJlbBgBIAEoCVIFbGFiZWwSHgoKY29uZmlkZW5jZRgCIAEoAl'
    'IKY29uZmlkZW5jZRITCgVtaW5feBgDIAEoAlIEbWluWBITCgVtaW5feRgEIAEoAlIEbWluWRIT'
    'CgVtYXhfeBgFIAEoAlIEbWF4WBITCgVtYXhfeRgGIAEoAlIEbWF4WQ==');

@$core.Deprecated('Use foundClassDescriptor instead')
const FoundClass$json = {
  '1': 'FoundClass',
  '2': [
    {'1': 'label', '3': 1, '4': 1, '5': 9, '10': 'label'},
    {'1': 'confidence', '3': 2, '4': 1, '5': 2, '10': 'confidence'},
  ],
};

/// Descriptor for `FoundClass`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List foundClassDescriptor = $convert.base64Decode(
    'CgpGb3VuZENsYXNzEhQKBWxhYmVsGAEgASgJUgVsYWJlbBIeCgpjb25maWRlbmNlGAIgASgCUg'
    'pjb25maWRlbmNl');

@$core.Deprecated('Use modelItemDescriptor instead')
const ModelItem$json = {
  '1': 'ModelItem',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'detection', '3': 2, '4': 1, '5': 8, '10': 'detection'},
    {'1': 'sha256', '3': 3, '4': 1, '5': 9, '10': 'sha256'},
    {'1': 'size', '3': 4, '4': 1, '5': 3, '10': 'size'},
    {'1': 'part_size', '3': 5, '4': 1, '5': 5, '10': 'partSize'},
    {'1': 'part_names', '3': 6, '4': 3, '5': 9, '10': 'partNames'},
    {'1': 'threshold', '3': 7, '4': 1, '5': 2, '10': 'threshold'},
    {'1': 'input_width', '3': 8, '4': 1, '5': 5, '10': 'inputWidth'},
    {'1': 'input_height', '3': 9, '4': 1, '5': 5, '10': 'inputHeight'},
    {'1': 'labels', '3': 10, '4': 3, '5': 9, '10': 'labels'},
  ],
};

/// Descriptor for `ModelItem`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List modelItemDescriptor = $convert.base64Decode(
    'CglNb2RlbEl0ZW0SEgoEbmFtZRgBIAEoCVIEbmFtZRIcCglkZXRlY3Rpb24YAiABKAhSCWRldG'
    'VjdGlvbhIWCgZzaGEyNTYYAyABKAlSBnNoYTI1NhISCgRzaXplGAQgASgDUgRzaXplEhsKCXBh'
    'cnRfc2l6ZRgFIAEoBVIIcGFydFNpemUSHQoKcGFydF9uYW1lcxgGIAMoCVIJcGFydE5hbWVzEh'
    'wKCXRocmVzaG9sZBgHIAEoAlIJdGhyZXNob2xkEh8KC2lucHV0X3dpZHRoGAggASgFUgppbnB1'
    'dFdpZHRoEiEKDGlucHV0X2hlaWdodBgJIAEoBVILaW5wdXRIZWlnaHQSFgoGbGFiZWxzGAogAy'
    'gJUgZsYWJlbHM=');

@$core.Deprecated('Use personItemDescriptor instead')
const PersonItem$json = {
  '1': 'PersonItem',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'cover_photo_id', '3': 2, '4': 1, '5': 9, '10': 'coverPhotoId'},
  ],
};

/// Descriptor for `PersonItem`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List personItemDescriptor = $convert.base64Decode(
    'CgpQZXJzb25JdGVtEhIKBG5hbWUYASABKAlSBG5hbWUSJAoOY292ZXJfcGhvdG9faWQYAiABKA'
    'lSDGNvdmVyUGhvdG9JZA==');

@$core.Deprecated('Use albumItemDescriptor instead')
const AlbumItem$json = {
  '1': 'AlbumItem',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 2, '4': 1, '5': 9, '10': 'description'},
    {'1': 'cover_photo_id', '3': 3, '4': 1, '5': 9, '10': 'coverPhotoId'},
    {'1': 'updated_at', '3': 4, '4': 1, '5': 3, '10': 'updatedAt'},
  ],
};

/// Descriptor for `AlbumItem`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List albumItemDescriptor = $convert.base64Decode(
    'CglBbGJ1bUl0ZW0SEgoEbmFtZRgBIAEoCVIEbmFtZRIgCgtkZXNjcmlwdGlvbhgCIAEoCVILZG'
    'VzY3JpcHRpb24SJAoOY292ZXJfcGhvdG9faWQYAyABKAlSDGNvdmVyUGhvdG9JZBIdCgp1cGRh'
    'dGVkX2F0GAQgASgDUgl1cGRhdGVkQXQ=');
