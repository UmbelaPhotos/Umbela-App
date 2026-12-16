// This is a generated file - do not edit.
//
// Generated from v1/auth.proto.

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

@$core.Deprecated('Use identifyRequestDescriptor instead')
const IdentifyRequest$json = {
  '1': 'IdentifyRequest',
  '2': [
    {'1': 'nonce', '3': 1, '4': 1, '5': 12, '10': 'nonce'},
  ],
};

/// Descriptor for `IdentifyRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List identifyRequestDescriptor = $convert
    .base64Decode('Cg9JZGVudGlmeVJlcXVlc3QSFAoFbm9uY2UYASABKAxSBW5vbmNl');

@$core.Deprecated('Use identifyResponseDescriptor instead')
const IdentifyResponse$json = {
  '1': 'IdentifyResponse',
  '2': [
    {'1': 'signature', '3': 1, '4': 1, '5': 12, '10': 'signature'},
  ],
};

/// Descriptor for `IdentifyResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List identifyResponseDescriptor = $convert.base64Decode(
    'ChBJZGVudGlmeVJlc3BvbnNlEhwKCXNpZ25hdHVyZRgBIAEoDFIJc2lnbmF0dXJl');

@$core.Deprecated('Use challengeRequestDescriptor instead')
const ChallengeRequest$json = {
  '1': 'ChallengeRequest',
};

/// Descriptor for `ChallengeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List challengeRequestDescriptor =
    $convert.base64Decode('ChBDaGFsbGVuZ2VSZXF1ZXN0');

@$core.Deprecated('Use challengeResponseDescriptor instead')
const ChallengeResponse$json = {
  '1': 'ChallengeResponse',
  '2': [
    {'1': 'nonce', '3': 1, '4': 1, '5': 12, '10': 'nonce'},
  ],
};

/// Descriptor for `ChallengeResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List challengeResponseDescriptor = $convert
    .base64Decode('ChFDaGFsbGVuZ2VSZXNwb25zZRIUCgVub25jZRgBIAEoDFIFbm9uY2U=');

@$core.Deprecated('Use loginRequestDescriptor instead')
const LoginRequest$json = {
  '1': 'LoginRequest',
  '2': [
    {'1': 'nonce', '3': 1, '4': 1, '5': 12, '10': 'nonce'},
    {'1': 'signature', '3': 2, '4': 1, '5': 12, '10': 'signature'},
  ],
};

/// Descriptor for `LoginRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loginRequestDescriptor = $convert.base64Decode(
    'CgxMb2dpblJlcXVlc3QSFAoFbm9uY2UYASABKAxSBW5vbmNlEhwKCXNpZ25hdHVyZRgCIAEoDF'
    'IJc2lnbmF0dXJl');

@$core.Deprecated('Use loginResponseDescriptor instead')
const LoginResponse$json = {
  '1': 'LoginResponse',
  '2': [
    {'1': 'session_token', '3': 1, '4': 1, '5': 9, '10': 'sessionToken'},
    {
      '1': 'expires_in_seconds',
      '3': 2,
      '4': 1,
      '5': 3,
      '10': 'expiresInSeconds'
    },
  ],
};

/// Descriptor for `LoginResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List loginResponseDescriptor = $convert.base64Decode(
    'Cg1Mb2dpblJlc3BvbnNlEiMKDXNlc3Npb25fdG9rZW4YASABKAlSDHNlc3Npb25Ub2tlbhIsCh'
    'JleHBpcmVzX2luX3NlY29uZHMYAiABKANSEGV4cGlyZXNJblNlY29uZHM=');

@$core.Deprecated('Use shutdownRequestDescriptor instead')
const ShutdownRequest$json = {
  '1': 'ShutdownRequest',
};

/// Descriptor for `ShutdownRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List shutdownRequestDescriptor =
    $convert.base64Decode('Cg9TaHV0ZG93blJlcXVlc3Q=');

@$core.Deprecated('Use shutdownResponseDescriptor instead')
const ShutdownResponse$json = {
  '1': 'ShutdownResponse',
};

/// Descriptor for `ShutdownResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List shutdownResponseDescriptor =
    $convert.base64Decode('ChBTaHV0ZG93blJlc3BvbnNl');

const $core.Map<$core.String, $core.dynamic> AuthServiceBase$json = {
  '1': 'AuthService',
  '2': [
    {
      '1': 'Identify',
      '2': '.umbela.v1.IdentifyRequest',
      '3': '.umbela.v1.IdentifyResponse'
    },
    {
      '1': 'Challenge',
      '2': '.umbela.v1.ChallengeRequest',
      '3': '.umbela.v1.ChallengeResponse'
    },
    {
      '1': 'Login',
      '2': '.umbela.v1.LoginRequest',
      '3': '.umbela.v1.LoginResponse'
    },
    {
      '1': 'Shutdown',
      '2': '.umbela.v1.ShutdownRequest',
      '3': '.umbela.v1.ShutdownResponse'
    },
  ],
};

@$core.Deprecated('Use authServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    AuthServiceBase$messageJson = {
  '.umbela.v1.IdentifyRequest': IdentifyRequest$json,
  '.umbela.v1.IdentifyResponse': IdentifyResponse$json,
  '.umbela.v1.ChallengeRequest': ChallengeRequest$json,
  '.umbela.v1.ChallengeResponse': ChallengeResponse$json,
  '.umbela.v1.LoginRequest': LoginRequest$json,
  '.umbela.v1.LoginResponse': LoginResponse$json,
  '.umbela.v1.ShutdownRequest': ShutdownRequest$json,
  '.umbela.v1.ShutdownResponse': ShutdownResponse$json,
};

/// Descriptor for `AuthService`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List authServiceDescriptor = $convert.base64Decode(
    'CgtBdXRoU2VydmljZRJDCghJZGVudGlmeRIaLnVtYmVsYS52MS5JZGVudGlmeVJlcXVlc3QaGy'
    '51bWJlbGEudjEuSWRlbnRpZnlSZXNwb25zZRJGCglDaGFsbGVuZ2USGy51bWJlbGEudjEuQ2hh'
    'bGxlbmdlUmVxdWVzdBocLnVtYmVsYS52MS5DaGFsbGVuZ2VSZXNwb25zZRI6CgVMb2dpbhIXLn'
    'VtYmVsYS52MS5Mb2dpblJlcXVlc3QaGC51bWJlbGEudjEuTG9naW5SZXNwb25zZRJDCghTaHV0'
    'ZG93bhIaLnVtYmVsYS52MS5TaHV0ZG93blJlcXVlc3QaGy51bWJlbGEudjEuU2h1dGRvd25SZX'
    'Nwb25zZQ==');
