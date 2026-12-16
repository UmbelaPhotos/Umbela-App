// This is a generated file - do not edit.
//
// Generated from v1/sync.proto.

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

@$core.Deprecated('Use rowDescriptor instead')
const Row$json = {
  '1': 'Row',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'seq', '3': 2, '4': 1, '5': 3, '10': 'seq'},
    {'1': 'deleted', '3': 3, '4': 1, '5': 8, '10': 'deleted'},
    {'1': 'data', '3': 4, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `Row`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rowDescriptor = $convert.base64Decode(
    'CgNSb3cSDgoCaWQYASABKAlSAmlkEhAKA3NlcRgCIAEoA1IDc2VxEhgKB2RlbGV0ZWQYAyABKA'
    'hSB2RlbGV0ZWQSEgoEZGF0YRgEIAEoDFIEZGF0YQ==');

@$core.Deprecated('Use changesRequestDescriptor instead')
const ChangesRequest$json = {
  '1': 'ChangesRequest',
  '2': [
    {'1': 'since', '3': 1, '4': 1, '5': 3, '10': 'since'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

/// Descriptor for `ChangesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List changesRequestDescriptor = $convert.base64Decode(
    'Cg5DaGFuZ2VzUmVxdWVzdBIUCgVzaW5jZRgBIAEoA1IFc2luY2USFAoFbGltaXQYAiABKAVSBW'
    'xpbWl0');

@$core.Deprecated('Use changesResponseDescriptor instead')
const ChangesResponse$json = {
  '1': 'ChangesResponse',
  '2': [
    {'1': 'rows', '3': 1, '4': 3, '5': 11, '6': '.umbela.v1.Row', '10': 'rows'},
    {'1': 'last_seq', '3': 2, '4': 1, '5': 3, '10': 'lastSeq'},
    {'1': 'more', '3': 3, '4': 1, '5': 8, '10': 'more'},
  ],
};

/// Descriptor for `ChangesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List changesResponseDescriptor = $convert.base64Decode(
    'Cg9DaGFuZ2VzUmVzcG9uc2USIgoEcm93cxgBIAMoCzIOLnVtYmVsYS52MS5Sb3dSBHJvd3MSGQ'
    'oIbGFzdF9zZXEYAiABKANSB2xhc3RTZXESEgoEbW9yZRgDIAEoCFIEbW9yZQ==');

@$core.Deprecated('Use opDescriptor instead')
const Op$json = {
  '1': 'Op',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'base_seq', '3': 2, '4': 1, '5': 3, '10': 'baseSeq'},
    {'1': 'deleted', '3': 3, '4': 1, '5': 8, '10': 'deleted'},
    {'1': 'data', '3': 4, '4': 1, '5': 12, '10': 'data'},
    {'1': 'is_photo', '3': 5, '4': 1, '5': 8, '10': 'isPhoto'},
  ],
};

/// Descriptor for `Op`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List opDescriptor = $convert.base64Decode(
    'CgJPcBIOCgJpZBgBIAEoCVICaWQSGQoIYmFzZV9zZXEYAiABKANSB2Jhc2VTZXESGAoHZGVsZX'
    'RlZBgDIAEoCFIHZGVsZXRlZBISCgRkYXRhGAQgASgMUgRkYXRhEhkKCGlzX3Bob3RvGAUgASgI'
    'Ugdpc1Bob3Rv');

@$core.Deprecated('Use putRequestDescriptor instead')
const PutRequest$json = {
  '1': 'PutRequest',
  '2': [
    {'1': 'ops', '3': 1, '4': 3, '5': 11, '6': '.umbela.v1.Op', '10': 'ops'},
    {'1': 'remove_files', '3': 2, '4': 3, '5': 9, '10': 'removeFiles'},
  ],
};

/// Descriptor for `PutRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List putRequestDescriptor = $convert.base64Decode(
    'CgpQdXRSZXF1ZXN0Eh8KA29wcxgBIAMoCzINLnVtYmVsYS52MS5PcFIDb3BzEiEKDHJlbW92ZV'
    '9maWxlcxgCIAMoCVILcmVtb3ZlRmlsZXM=');

@$core.Deprecated('Use putResponseDescriptor instead')
const PutResponse$json = {
  '1': 'PutResponse',
  '2': [
    {
      '1': 'applied',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.umbela.v1.Row',
      '10': 'applied'
    },
    {
      '1': 'conflicts',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.umbela.v1.Row',
      '10': 'conflicts'
    },
  ],
};

/// Descriptor for `PutResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List putResponseDescriptor = $convert.base64Decode(
    'CgtQdXRSZXNwb25zZRIoCgdhcHBsaWVkGAEgAygLMg4udW1iZWxhLnYxLlJvd1IHYXBwbGllZB'
    'IsCgljb25mbGljdHMYAiADKAsyDi51bWJlbGEudjEuUm93Ugljb25mbGljdHM=');

@$core.Deprecated('Use putFileRequestDescriptor instead')
const PutFileRequest$json = {
  '1': 'PutFileRequest',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'data', '3': 2, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `PutFileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List putFileRequestDescriptor = $convert.base64Decode(
    'Cg5QdXRGaWxlUmVxdWVzdBISCgRuYW1lGAEgASgJUgRuYW1lEhIKBGRhdGEYAiABKAxSBGRhdG'
    'E=');

@$core.Deprecated('Use putFileResponseDescriptor instead')
const PutFileResponse$json = {
  '1': 'PutFileResponse',
};

/// Descriptor for `PutFileResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List putFileResponseDescriptor =
    $convert.base64Decode('Cg9QdXRGaWxlUmVzcG9uc2U=');

@$core.Deprecated('Use getFileRequestDescriptor instead')
const GetFileRequest$json = {
  '1': 'GetFileRequest',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `GetFileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getFileRequestDescriptor =
    $convert.base64Decode('Cg5HZXRGaWxlUmVxdWVzdBISCgRuYW1lGAEgASgJUgRuYW1l');

@$core.Deprecated('Use getModelRequestDescriptor instead')
const GetModelRequest$json = {
  '1': 'GetModelRequest',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'offset', '3': 2, '4': 1, '5': 3, '10': 'offset'},
  ],
};

/// Descriptor for `GetModelRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getModelRequestDescriptor = $convert.base64Decode(
    'Cg9HZXRNb2RlbFJlcXVlc3QSEgoEbmFtZRgBIAEoCVIEbmFtZRIWCgZvZmZzZXQYAiABKANSBm'
    '9mZnNldA==');

@$core.Deprecated('Use chunkDescriptor instead')
const Chunk$json = {
  '1': 'Chunk',
  '2': [
    {'1': 'data', '3': 1, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `Chunk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chunkDescriptor =
    $convert.base64Decode('CgVDaHVuaxISCgRkYXRhGAEgASgMUgRkYXRh');

const $core.Map<$core.String, $core.dynamic> SyncServiceBase$json = {
  '1': 'SyncService',
  '2': [
    {
      '1': 'Changes',
      '2': '.umbela.v1.ChangesRequest',
      '3': '.umbela.v1.ChangesResponse'
    },
    {'1': 'Put', '2': '.umbela.v1.PutRequest', '3': '.umbela.v1.PutResponse'},
    {
      '1': 'PutFile',
      '2': '.umbela.v1.PutFileRequest',
      '3': '.umbela.v1.PutFileResponse'
    },
    {
      '1': 'GetFile',
      '2': '.umbela.v1.GetFileRequest',
      '3': '.umbela.v1.Chunk',
      '6': true
    },
    {
      '1': 'GetModel',
      '2': '.umbela.v1.GetModelRequest',
      '3': '.umbela.v1.Chunk',
      '6': true
    },
  ],
};

@$core.Deprecated('Use syncServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    SyncServiceBase$messageJson = {
  '.umbela.v1.ChangesRequest': ChangesRequest$json,
  '.umbela.v1.ChangesResponse': ChangesResponse$json,
  '.umbela.v1.Row': Row$json,
  '.umbela.v1.PutRequest': PutRequest$json,
  '.umbela.v1.Op': Op$json,
  '.umbela.v1.PutResponse': PutResponse$json,
  '.umbela.v1.PutFileRequest': PutFileRequest$json,
  '.umbela.v1.PutFileResponse': PutFileResponse$json,
  '.umbela.v1.GetFileRequest': GetFileRequest$json,
  '.umbela.v1.Chunk': Chunk$json,
  '.umbela.v1.GetModelRequest': GetModelRequest$json,
};

/// Descriptor for `SyncService`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List syncServiceDescriptor = $convert.base64Decode(
    'CgtTeW5jU2VydmljZRJACgdDaGFuZ2VzEhkudW1iZWxhLnYxLkNoYW5nZXNSZXF1ZXN0GhoudW'
    '1iZWxhLnYxLkNoYW5nZXNSZXNwb25zZRI0CgNQdXQSFS51bWJlbGEudjEuUHV0UmVxdWVzdBoW'
    'LnVtYmVsYS52MS5QdXRSZXNwb25zZRJACgdQdXRGaWxlEhkudW1iZWxhLnYxLlB1dEZpbGVSZX'
    'F1ZXN0GhoudW1iZWxhLnYxLlB1dEZpbGVSZXNwb25zZRI4CgdHZXRGaWxlEhkudW1iZWxhLnYx'
    'LkdldEZpbGVSZXF1ZXN0GhAudW1iZWxhLnYxLkNodW5rMAESOgoIR2V0TW9kZWwSGi51bWJlbG'
    'EudjEuR2V0TW9kZWxSZXF1ZXN0GhAudW1iZWxhLnYxLkNodW5rMAE=');
