//
//  Generated code. Do not modify.
//  source: v1/sync.proto
//

import "package:connectrpc/connect.dart" as connect;
import "sync.pb.dart" as v1sync;

/// The server only stores encrypted rows and files: it cannot open them.
abstract final class SyncService {
  /// Fully-qualified name of the SyncService service.
  static const name = 'umbela.v1.SyncService';

  /// Rows written after `since`, oldest first.
  static const changes = connect.Spec(
    '/$name/Changes',
    connect.StreamType.unary,
    v1sync.ChangesRequest.new,
    v1sync.ChangesResponse.new,
  );

  /// Writes every op, or none when one of them collides.
  static const put = connect.Spec(
    '/$name/Put',
    connect.StreamType.unary,
    v1sync.PutRequest.new,
    v1sync.PutResponse.new,
  );

  static const putFile = connect.Spec(
    '/$name/PutFile',
    connect.StreamType.unary,
    v1sync.PutFileRequest.new,
    v1sync.PutFileResponse.new,
  );

  static const getFile = connect.Spec(
    '/$name/GetFile',
    connect.StreamType.server,
    v1sync.GetFileRequest.new,
    v1sync.Chunk.new,
  );

  /// The files of the models the app runs. They are public and not encrypted:
  /// the app checks their SHA-256.
  static const getModel = connect.Spec(
    '/$name/GetModel',
    connect.StreamType.server,
    v1sync.GetModelRequest.new,
    v1sync.Chunk.new,
  );
}
