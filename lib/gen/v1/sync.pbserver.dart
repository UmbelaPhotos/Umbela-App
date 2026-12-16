// This is a generated file - do not edit.
//
// Generated from v1/sync.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'sync.pb.dart' as $0;
import 'sync.pbjson.dart';

export 'sync.pb.dart';

abstract class SyncServiceBase extends $pb.GeneratedService {
  $async.Future<$0.ChangesResponse> changes(
      $pb.ServerContext ctx, $0.ChangesRequest request);
  $async.Future<$0.PutResponse> put(
      $pb.ServerContext ctx, $0.PutRequest request);
  $async.Future<$0.PutFileResponse> putFile(
      $pb.ServerContext ctx, $0.PutFileRequest request);
  $async.Future<$0.Chunk> getFile(
      $pb.ServerContext ctx, $0.GetFileRequest request);
  $async.Future<$0.Chunk> getModel(
      $pb.ServerContext ctx, $0.GetModelRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Changes':
        return $0.ChangesRequest();
      case 'Put':
        return $0.PutRequest();
      case 'PutFile':
        return $0.PutFileRequest();
      case 'GetFile':
        return $0.GetFileRequest();
      case 'GetModel':
        return $0.GetModelRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Changes':
        return changes(ctx, request as $0.ChangesRequest);
      case 'Put':
        return put(ctx, request as $0.PutRequest);
      case 'PutFile':
        return putFile(ctx, request as $0.PutFileRequest);
      case 'GetFile':
        return getFile(ctx, request as $0.GetFileRequest);
      case 'GetModel':
        return getModel(ctx, request as $0.GetModelRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => SyncServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => SyncServiceBase$messageJson;
}
