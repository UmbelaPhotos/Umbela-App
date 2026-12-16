//
//  Generated code. Do not modify.
//  source: v1/sync.proto
//

import "package:connectrpc/connect.dart" as connect;
import "sync.pb.dart" as v1sync;
import "sync.connect.spec.dart" as specs;

/// The server only stores encrypted rows and files: it cannot open them.
extension type SyncServiceClient (connect.Transport _transport) {
  /// Rows written after `since`, oldest first.
  Future<v1sync.ChangesResponse> changes(
    v1sync.ChangesRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.SyncService.changes,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Writes every op, or none when one of them collides.
  Future<v1sync.PutResponse> put(
    v1sync.PutRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.SyncService.put,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Future<v1sync.PutFileResponse> putFile(
    v1sync.PutFileRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.SyncService.putFile,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Stream<v1sync.Chunk> getFile(
    v1sync.GetFileRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).server(
      specs.SyncService.getFile,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// The files of the models the app runs. They are public and not encrypted:
  /// the app checks their SHA-256.
  Stream<v1sync.Chunk> getModel(
    v1sync.GetModelRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).server(
      specs.SyncService.getModel,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }
}
