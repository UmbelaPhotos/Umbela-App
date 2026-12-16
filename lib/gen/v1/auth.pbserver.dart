// This is a generated file - do not edit.
//
// Generated from v1/auth.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'auth.pb.dart' as $0;
import 'auth.pbjson.dart';

export 'auth.pb.dart';

abstract class AuthServiceBase extends $pb.GeneratedService {
  $async.Future<$0.IdentifyResponse> identify(
      $pb.ServerContext ctx, $0.IdentifyRequest request);
  $async.Future<$0.ChallengeResponse> challenge(
      $pb.ServerContext ctx, $0.ChallengeRequest request);
  $async.Future<$0.LoginResponse> login(
      $pb.ServerContext ctx, $0.LoginRequest request);
  $async.Future<$0.ShutdownResponse> shutdown(
      $pb.ServerContext ctx, $0.ShutdownRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Identify':
        return $0.IdentifyRequest();
      case 'Challenge':
        return $0.ChallengeRequest();
      case 'Login':
        return $0.LoginRequest();
      case 'Shutdown':
        return $0.ShutdownRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Identify':
        return identify(ctx, request as $0.IdentifyRequest);
      case 'Challenge':
        return challenge(ctx, request as $0.ChallengeRequest);
      case 'Login':
        return login(ctx, request as $0.LoginRequest);
      case 'Shutdown':
        return shutdown(ctx, request as $0.ShutdownRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => AuthServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => AuthServiceBase$messageJson;
}
