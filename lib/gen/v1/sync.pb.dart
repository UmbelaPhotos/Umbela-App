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

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

class Row extends $pb.GeneratedMessage {
  factory Row({
    $core.String? id,
    $fixnum.Int64? seq,
    $core.bool? deleted,
    $core.List<$core.int>? data,
  }) {
    final result = Row._();
    if (id != null) result.id = id;
    if (seq != null) result.seq = seq;
    if (deleted != null) result.deleted = deleted;
    if (data != null) result.data = data;
    return result;
  }

  Row._();

  factory Row.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Row()..mergeFromBuffer(data, registry);
  factory Row.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Row()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Row',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: Row.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'seq')
    ..aOB(3, _omitFieldNames ? '' : 'deleted')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Row clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Row copyWith(void Function(Row) updates) =>
      super.copyWith((message) => updates(message as Row)) as Row;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Row() / Row.new instead')
  static Row create() => Row._();
  static $pb.GeneratedMessage $_createMessage() => Row._();
  @$core.override
  Row createEmptyInstance() => Row._();
  @$core.pragma('dart2js:noInline')
  static Row getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Row>(Row.$_createMessage);
  static Row? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get seq => $_getI64(1);
  @$pb.TagNumber(2)
  set seq($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSeq() => $_has(1);
  @$pb.TagNumber(2)
  void clearSeq() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get deleted => $_getBF(2);
  @$pb.TagNumber(3)
  set deleted($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDeleted() => $_has(2);
  @$pb.TagNumber(3)
  void clearDeleted() => $_clearField(3);

  /// Encrypted Item, empty when deleted.
  @$pb.TagNumber(4)
  $core.List<$core.int> get data => $_getN(3);
  @$pb.TagNumber(4)
  set data($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasData() => $_has(3);
  @$pb.TagNumber(4)
  void clearData() => $_clearField(4);
}

class ChangesRequest extends $pb.GeneratedMessage {
  factory ChangesRequest({
    $fixnum.Int64? since,
    $core.int? limit,
  }) {
    final result = ChangesRequest._();
    if (since != null) result.since = since;
    if (limit != null) result.limit = limit;
    return result;
  }

  ChangesRequest._();

  factory ChangesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChangesRequest()..mergeFromBuffer(data, registry);
  factory ChangesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChangesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChangesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: ChangesRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'since')
    ..aI(2, _omitFieldNames ? '' : 'limit')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangesRequest copyWith(void Function(ChangesRequest) updates) =>
      super.copyWith((message) => updates(message as ChangesRequest))
          as ChangesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChangesRequest() / ChangesRequest.new instead')
  static ChangesRequest create() => ChangesRequest._();
  static $pb.GeneratedMessage $_createMessage() => ChangesRequest._();
  @$core.override
  ChangesRequest createEmptyInstance() => ChangesRequest._();
  @$core.pragma('dart2js:noInline')
  static ChangesRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChangesRequest>(
          ChangesRequest.$_createMessage);
  static ChangesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get since => $_getI64(0);
  @$pb.TagNumber(1)
  set since($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSince() => $_has(0);
  @$pb.TagNumber(1)
  void clearSince() => $_clearField(1);

  /// Max rows; 0 means the server default. The server caps it.
  @$pb.TagNumber(2)
  $core.int get limit => $_getIZ(1);
  @$pb.TagNumber(2)
  set limit($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);
}

class ChangesResponse extends $pb.GeneratedMessage {
  factory ChangesResponse({
    $core.Iterable<Row>? rows,
    $fixnum.Int64? lastSeq,
    $core.bool? more,
  }) {
    final result = ChangesResponse._();
    if (rows != null) result.rows.addAll(rows);
    if (lastSeq != null) result.lastSeq = lastSeq;
    if (more != null) result.more = more;
    return result;
  }

  ChangesResponse._();

  factory ChangesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChangesResponse()..mergeFromBuffer(data, registry);
  factory ChangesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChangesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChangesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: ChangesResponse.$_createMessage)
    ..pPM<Row>(1, _omitFieldNames ? '' : 'rows',
        subBuilder: Row.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'lastSeq')
    ..aOB(3, _omitFieldNames ? '' : 'more')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangesResponse copyWith(void Function(ChangesResponse) updates) =>
      super.copyWith((message) => updates(message as ChangesResponse))
          as ChangesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChangesResponse() / ChangesResponse.new instead')
  static ChangesResponse create() => ChangesResponse._();
  static $pb.GeneratedMessage $_createMessage() => ChangesResponse._();
  @$core.override
  ChangesResponse createEmptyInstance() => ChangesResponse._();
  @$core.pragma('dart2js:noInline')
  static ChangesResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChangesResponse>(
          ChangesResponse.$_createMessage);
  static ChangesResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Row> get rows => $_getList(0);

  /// Highest seq of the server: lower than the client's cursor means the
  /// server went back in time and the client has to start over.
  @$pb.TagNumber(2)
  $fixnum.Int64 get lastSeq => $_getI64(1);
  @$pb.TagNumber(2)
  set lastSeq($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLastSeq() => $_has(1);
  @$pb.TagNumber(2)
  void clearLastSeq() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get more => $_getBF(2);
  @$pb.TagNumber(3)
  set more($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMore() => $_has(2);
  @$pb.TagNumber(3)
  void clearMore() => $_clearField(3);
}

class Op extends $pb.GeneratedMessage {
  factory Op({
    $core.String? id,
    $fixnum.Int64? baseSeq,
    $core.bool? deleted,
    $core.List<$core.int>? data,
    $core.bool? isPhoto,
  }) {
    final result = Op._();
    if (id != null) result.id = id;
    if (baseSeq != null) result.baseSeq = baseSeq;
    if (deleted != null) result.deleted = deleted;
    if (data != null) result.data = data;
    if (isPhoto != null) result.isPhoto = isPhoto;
    return result;
  }

  Op._();

  factory Op.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Op()..mergeFromBuffer(data, registry);
  factory Op.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Op()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Op',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: Op.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'baseSeq')
    ..aOB(3, _omitFieldNames ? '' : 'deleted')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..aOB(5, _omitFieldNames ? '' : 'isPhoto')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Op clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Op copyWith(void Function(Op) updates) =>
      super.copyWith((message) => updates(message as Op)) as Op;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Op() / Op.new instead')
  static Op create() => Op._();
  static $pb.GeneratedMessage $_createMessage() => Op._();
  @$core.override
  Op createEmptyInstance() => Op._();
  @$core.pragma('dart2js:noInline')
  static Op getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Op>(Op.$_createMessage);
  static Op? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  /// seq of the row being replaced; 0 when it must not exist (or was deleted).
  @$pb.TagNumber(2)
  $fixnum.Int64 get baseSeq => $_getI64(1);
  @$pb.TagNumber(2)
  set baseSeq($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBaseSeq() => $_has(1);
  @$pb.TagNumber(2)
  void clearBaseSeq() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get deleted => $_getBF(2);
  @$pb.TagNumber(3)
  set deleted($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDeleted() => $_has(2);
  @$pb.TagNumber(3)
  void clearDeleted() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get data => $_getN(3);
  @$pb.TagNumber(4)
  set data($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasData() => $_has(3);
  @$pb.TagNumber(4)
  void clearData() => $_clearField(4);

  /// Photos are tracked for the models that have not processed them.
  @$pb.TagNumber(5)
  $core.bool get isPhoto => $_getBF(4);
  @$pb.TagNumber(5)
  set isPhoto($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIsPhoto() => $_has(4);
  @$pb.TagNumber(5)
  void clearIsPhoto() => $_clearField(5);
}

class PutRequest extends $pb.GeneratedMessage {
  factory PutRequest({
    $core.Iterable<Op>? ops,
    $core.Iterable<$core.String>? removeFiles,
  }) {
    final result = PutRequest._();
    if (ops != null) result.ops.addAll(ops);
    if (removeFiles != null) result.removeFiles.addAll(removeFiles);
    return result;
  }

  PutRequest._();

  factory PutRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutRequest()..mergeFromBuffer(data, registry);
  factory PutRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: PutRequest.$_createMessage)
    ..pPM<Op>(1, _omitFieldNames ? '' : 'ops', subBuilder: Op.$_createMessage)
    ..pPS(2, _omitFieldNames ? '' : 'removeFiles')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutRequest copyWith(void Function(PutRequest) updates) =>
      super.copyWith((message) => updates(message as PutRequest)) as PutRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutRequest() / PutRequest.new instead')
  static PutRequest create() => PutRequest._();
  static $pb.GeneratedMessage $_createMessage() => PutRequest._();
  @$core.override
  PutRequest createEmptyInstance() => PutRequest._();
  @$core.pragma('dart2js:noInline')
  static PutRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PutRequest>(PutRequest.$_createMessage);
  static PutRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Op> get ops => $_getList(0);

  /// File names to erase once the ops are written.
  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get removeFiles => $_getList(1);
}

class PutResponse extends $pb.GeneratedMessage {
  factory PutResponse({
    $core.Iterable<Row>? applied,
    $core.Iterable<Row>? conflicts,
  }) {
    final result = PutResponse._();
    if (applied != null) result.applied.addAll(applied);
    if (conflicts != null) result.conflicts.addAll(conflicts);
    return result;
  }

  PutResponse._();

  factory PutResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutResponse()..mergeFromBuffer(data, registry);
  factory PutResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: PutResponse.$_createMessage)
    ..pPM<Row>(1, _omitFieldNames ? '' : 'applied',
        subBuilder: Row.$_createMessage)
    ..pPM<Row>(2, _omitFieldNames ? '' : 'conflicts',
        subBuilder: Row.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutResponse copyWith(void Function(PutResponse) updates) =>
      super.copyWith((message) => updates(message as PutResponse))
          as PutResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutResponse() / PutResponse.new instead')
  static PutResponse create() => PutResponse._();
  static $pb.GeneratedMessage $_createMessage() => PutResponse._();
  @$core.override
  PutResponse createEmptyInstance() => PutResponse._();
  @$core.pragma('dart2js:noInline')
  static PutResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PutResponse>(
          PutResponse.$_createMessage);
  static PutResponse? _defaultInstance;

  /// The new seq of every op; empty when there are conflicts.
  @$pb.TagNumber(1)
  $pb.PbList<Row> get applied => $_getList(0);

  /// The current rows of the ops that collided (seq 0: no such row).
  @$pb.TagNumber(2)
  $pb.PbList<Row> get conflicts => $_getList(1);
}

class PutFileRequest extends $pb.GeneratedMessage {
  factory PutFileRequest({
    $core.String? name,
    $core.List<$core.int>? data,
  }) {
    final result = PutFileRequest._();
    if (name != null) result.name = name;
    if (data != null) result.data = data;
    return result;
  }

  PutFileRequest._();

  factory PutFileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFileRequest()..mergeFromBuffer(data, registry);
  factory PutFileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFileRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: PutFileRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFileRequest copyWith(void Function(PutFileRequest) updates) =>
      super.copyWith((message) => updates(message as PutFileRequest))
          as PutFileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutFileRequest() / PutFileRequest.new instead')
  static PutFileRequest create() => PutFileRequest._();
  static $pb.GeneratedMessage $_createMessage() => PutFileRequest._();
  @$core.override
  PutFileRequest createEmptyInstance() => PutFileRequest._();
  @$core.pragma('dart2js:noInline')
  static PutFileRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PutFileRequest>(
          PutFileRequest.$_createMessage);
  static PutFileRequest? _defaultInstance;

  /// UUIDv4 chosen by the client.
  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get data => $_getN(1);
  @$pb.TagNumber(2)
  set data($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasData() => $_has(1);
  @$pb.TagNumber(2)
  void clearData() => $_clearField(2);
}

class PutFileResponse extends $pb.GeneratedMessage {
  factory PutFileResponse() => PutFileResponse._();

  PutFileResponse._();

  factory PutFileResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFileResponse()..mergeFromBuffer(data, registry);
  factory PutFileResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PutFileResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PutFileResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: PutFileResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFileResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PutFileResponse copyWith(void Function(PutFileResponse) updates) =>
      super.copyWith((message) => updates(message as PutFileResponse))
          as PutFileResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PutFileResponse() / PutFileResponse.new instead')
  static PutFileResponse create() => PutFileResponse._();
  static $pb.GeneratedMessage $_createMessage() => PutFileResponse._();
  @$core.override
  PutFileResponse createEmptyInstance() => PutFileResponse._();
  @$core.pragma('dart2js:noInline')
  static PutFileResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PutFileResponse>(
          PutFileResponse.$_createMessage);
  static PutFileResponse? _defaultInstance;
}

class GetFileRequest extends $pb.GeneratedMessage {
  factory GetFileRequest({
    $core.String? name,
  }) {
    final result = GetFileRequest._();
    if (name != null) result.name = name;
    return result;
  }

  GetFileRequest._();

  factory GetFileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFileRequest()..mergeFromBuffer(data, registry);
  factory GetFileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetFileRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetFileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: GetFileRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetFileRequest copyWith(void Function(GetFileRequest) updates) =>
      super.copyWith((message) => updates(message as GetFileRequest))
          as GetFileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetFileRequest() / GetFileRequest.new instead')
  static GetFileRequest create() => GetFileRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetFileRequest._();
  @$core.override
  GetFileRequest createEmptyInstance() => GetFileRequest._();
  @$core.pragma('dart2js:noInline')
  static GetFileRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetFileRequest>(
          GetFileRequest.$_createMessage);
  static GetFileRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);
}

class GetModelRequest extends $pb.GeneratedMessage {
  factory GetModelRequest({
    $core.String? name,
    $fixnum.Int64? offset,
  }) {
    final result = GetModelRequest._();
    if (name != null) result.name = name;
    if (offset != null) result.offset = offset;
    return result;
  }

  GetModelRequest._();

  factory GetModelRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetModelRequest()..mergeFromBuffer(data, registry);
  factory GetModelRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetModelRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetModelRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: GetModelRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aInt64(2, _omitFieldNames ? '' : 'offset')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetModelRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetModelRequest copyWith(void Function(GetModelRequest) updates) =>
      super.copyWith((message) => updates(message as GetModelRequest))
          as GetModelRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetModelRequest() / GetModelRequest.new instead')
  static GetModelRequest create() => GetModelRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetModelRequest._();
  @$core.override
  GetModelRequest createEmptyInstance() => GetModelRequest._();
  @$core.pragma('dart2js:noInline')
  static GetModelRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetModelRequest>(
          GetModelRequest.$_createMessage);
  static GetModelRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  /// Bytes the app already has: a download cut short goes on from there.
  @$pb.TagNumber(2)
  $fixnum.Int64 get offset => $_getI64(1);
  @$pb.TagNumber(2)
  set offset($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOffset() => $_has(1);
  @$pb.TagNumber(2)
  void clearOffset() => $_clearField(2);
}

class Chunk extends $pb.GeneratedMessage {
  factory Chunk({
    $core.List<$core.int>? data,
  }) {
    final result = Chunk._();
    if (data != null) result.data = data;
    return result;
  }

  Chunk._();

  factory Chunk.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Chunk()..mergeFromBuffer(data, registry);
  factory Chunk.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Chunk()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Chunk',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'umbela.v1'),
      createEmptyInstance: Chunk.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Chunk clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Chunk copyWith(void Function(Chunk) updates) =>
      super.copyWith((message) => updates(message as Chunk)) as Chunk;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Chunk() / Chunk.new instead')
  static Chunk create() => Chunk._();
  static $pb.GeneratedMessage $_createMessage() => Chunk._();
  @$core.override
  Chunk createEmptyInstance() => Chunk._();
  @$core.pragma('dart2js:noInline')
  static Chunk getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Chunk>(Chunk.$_createMessage);
  static Chunk? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get data => $_getN(0);
  @$pb.TagNumber(1)
  set data($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);
}

/// The server only stores encrypted rows and files: it cannot open them.
class SyncServiceApi {
  final $pb.RpcClient _client;

  SyncServiceApi(this._client);

  /// Rows written after `since`, oldest first.
  $async.Future<ChangesResponse> changes(
          $pb.ClientContext? ctx, ChangesRequest request) =>
      _client.invoke<ChangesResponse>(
          ctx, 'SyncService', 'Changes', request, ChangesResponse());

  /// Writes every op, or none when one of them collides.
  $async.Future<PutResponse> put($pb.ClientContext? ctx, PutRequest request) =>
      _client.invoke<PutResponse>(
          ctx, 'SyncService', 'Put', request, PutResponse());
  $async.Future<PutFileResponse> putFile(
          $pb.ClientContext? ctx, PutFileRequest request) =>
      _client.invoke<PutFileResponse>(
          ctx, 'SyncService', 'PutFile', request, PutFileResponse());
  $async.Future<Chunk> getFile(
          $pb.ClientContext? ctx, GetFileRequest request) =>
      _client.invoke<Chunk>(ctx, 'SyncService', 'GetFile', request, Chunk());

  /// The files of the models the app runs. They are public and not encrypted:
  /// the app checks their SHA-256.
  $async.Future<Chunk> getModel(
          $pb.ClientContext? ctx, GetModelRequest request) =>
      _client.invoke<Chunk>(ctx, 'SyncService', 'GetModel', request, Chunk());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
